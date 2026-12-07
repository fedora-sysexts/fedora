#!/bin/bash

# SPDX-FileCopyrightText: Timothée Ravier <tim@siosm.fr>
# SPDX-License-Identifier: MIT

# Re-generate the GitHub workflows based on templates. We do not use a matrix
# build strategy in GitHub worflows to reduce overall build time and avoid
# pulling the same base container image multiple time, once for each individual
# job.

set -euo pipefail
# set -x

find_action_version() {
    local -r action="${1}"
    local -r workflow=".github/workflows/pages.yml"
    if [[ $(command -v yq) ]]; then
        yq ".jobs.build.steps[] | select(.name == \"${action}\")| .uses" < "${workflow}"
    else
        python3 -c 'import sys, yaml, json; y=yaml.safe_load(sys.stdin.read()); print(json.dumps(y))' \
            < ${workflow} \
            | jq -r ".jobs.build.steps[] | select(.name == \"${action}\")| .uses"
    fi
}

main() {
    if [[ ! -d .github ]] || [[ ! -d .git ]]; then
        echo "This script must be run at the root of the repo"
        exit 1
    fi

    local -r tmpl=".github/workflow-templates"
    if [[ ! -d "${tmpl}" ]]; then
        echo "Could not find the templates. Is this script run from the root of the repo?"
        exit 1
    fi

    # Remove all existing worflows
    rm -f "./.github/workflows/containers"*".yml"
    rm -f "./.github/workflows/sysexts"*".yml"

    local -r releaseurl="https://github.com/\${{ github.repository }}/releases/download"

    local -r registry="quay.io/fedora-ostree-desktops"

    local -r runner="ubuntu-26.04"

    arches=(
        'x86_64'
        'aarch64'
    )

    variants=(
        'base-atomic'
        'silverblue'
        'kinoite'
    )

    releases=(
        '44'
        '45'
    )

    # Get action versions
    declare -A actions
    actions["actions/checkout"]="$(find_action_version "Checkout")"

    # Generate image list
    declare -a images
    for variant in "${variants[@]}"; do
        for release in "${releases[@]}"; do
            images+=("${registry}/${variant}:${release}")
        done
    done
    # Manually add Fedora CoreOS
    images+=(
        'quay.io/fedora/fedora-coreos:stable'
        'quay.io/fedora/fedora-coreos:next'
    )
    echo "Generating workflow for images:"
    for image in "${images[@]}"; do
        echo "- ${image}"
    done

    # Generate jobname list
    declare -A jobnames
    for variant in "${variants[@]}"; do
        for release in "${releases[@]}"; do
            case "${variant}" in
            "base-atomic")
                jobnames["${registry}/${variant}:${release}"]="fedora-${release}"
                ;;
            *)
                jobnames["${registry}/${variant}:${release}"]="fedora-${variant}-${release}"
                ;;
            esac
        done
    done
    # Manually add Fedora CoreOS
    jobnames["quay.io/fedora/fedora-coreos:stable"]="fedora-coreos-stable"
    jobnames["quay.io/fedora/fedora-coreos:next"]="fedora-coreos-next"

    # Get the list of sysexts for each image and each arch
    declare -A sysexts
    for arch in "${arches[@]}"; do
        for image in "${images[@]}"; do
            list=()
            for s in $(git ls-tree -d --name-only HEAD | grep -Ev ".github|docs|LICENSES"); do
                pushd "${s}" > /dev/null
                # Only require the architecture to be explicitly listed for non x86_64 for now
                if [[ "${arch}" == "x86_64" ]]; then
                    if [[ $(just targets | grep -c "${image}") == "1" ]]; then
                        list+=("${s}")
                    fi
                else
                    if [[ $(just targets | grep -cE "${image} .*${arch}.*") == "1" ]]; then
                        list+=("${s}")
                    fi
                fi
                popd > /dev/null
            done
            sysexts["${image}-${arch}"]="$(echo "${list[@]}" | tr ' ' ';')"
        done
    done

    # Generate EROFS sysexts workflows
    {
    sed -e "s|%%RELEASEURL%%|${releaseurl}|g" \
        "${tmpl}/00_sysexts_header"

    for arch in "${arches[@]}"; do
        runson="${runner}"
        if [[ "${arch}" == "aarch64" ]]; then
            runson="${runner}-arm"
        fi
        for image in "${images[@]}"; do
            sed -e "s|%%JOBNAME%%|${jobnames["${image}"]}-${arch}|g" \
                -e "s|%%RUNSON%%|${runson}|g" \
                -e "s|%%IMAGE%%|${image}|g" \
                -e "s|%%ACTIONS_CHECKOUT%%|${actions["actions/checkout"]}|g" \
                "${tmpl}/10_sysexts_build_header"
            echo ""
            for s in $(echo "${sysexts["${image}-${arch}"]}" | tr ';' ' '); do
                sed "s|%%SYSEXT%%|${s}|g" "${tmpl}/15_sysexts_build"
                echo ""
            done
        done
    done

    sed -e "s|%%RUNSON%%|${runner}|g" \
        "${tmpl}/20_sysexts_gather_header"
    for jobname in "${jobnames[@]}"; do
        for arch in "${arches[@]}"; do
            echo "      - build-${jobname}-${arch}"
        done
    done
    sed -e "s|%%ACTIONS_CHECKOUT%%|${actions["actions/checkout"]}|g" \
        "${tmpl}/20_sysexts_gather"
    } > ".github/workflows/sysexts-fedora.yml"
}

main "${@}"
