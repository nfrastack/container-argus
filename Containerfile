# SPDX-FileCopyrightText: © 2026 Nfrastack <code@nfrastack.com>
#
# SPDX-License-Identifier: MIT

ARG BASE_IMAGE

FROM ${BASE_IMAGE}

LABEL \
        org.opencontainers.image.title="Release Argus" \
        org.opencontainers.image.description="Release and update dashboard" \
        org.opencontainers.image.url="https://hub.docker.com/r/nfrastack/argus" \
        org.opencontainers.image.documentation="https://github.com/nfrastack/container-argus/blob/main/README.md" \
        org.opencontainers.image.source="https://github.com/nfrastack/container-argus.git" \
        org.opencontainers.image.authors="Nfrastack <code@nfrastack.com>" \
        org.opencontainers.image.vendor="Nfrastack <https://www.nfrastack.com>" \
        org.opencontainers.image.licenses="MIT"

COPY CHANGELOG.md LICENSE README.md build-rules /usr/src/container/

ARG \
    ARGUS_VERSION="0.43.6" \
    ARGUS_REPO_URL="https://github.com/release-argus/Argus" \
    GOLANG_VERSION \
    GIT_SHA

ENV \
    IMAGE_NAME="nfrastack/argus" \
    IMAGE_REPO_URL="https://github.com/nfrastack/container-argus/"

COPY build-assets /build-assets

RUN echo "" && \
    set -a && \
    BUILD_ENV=" \
                     ENABLE_NGINX=FALSE \
                     NGINX_SITE_ENABLED="argus" \
              " && \
    ARGUS_BUILD_DEPS_ALPINE=" \
                                    binutils \
                                    git \
                                    make \
                                " \
                                && \
    ARGUS_RUN_DEPS_ALPINE=" \
                                " \
                                && \
    \
    nfx build log image && \
    nfx user add --uid 10000 --gid 10000 --group argus --home /dev/null --shell /sbin/nologin argus && \
    nfx package update && \
    nfx package upgrade && \
    nfx package install \
                    ARGUS_BUILD_DEPS \
                    ARGUS_RUN_DEPS \
                    && \
    nfx package build go ${GOLANG_VERSION} buildtime && \
    nfx package build node nodepkg buildtime && \
    eval "$(nfx build repo clone "${ARGUS_REPO_URL}" "${ARGUS_VERSION}")" && \
    cd "${GIT_REPO_SRC}" && \
    nfx build assets src /build-assets/src "${GIT_REPO_SRC}" || true && \
    nfx build assets scripts /build-assets/scripts || true && \
    make build && \
    strip argus && \
    cp -R argus /usr/local/sbin && \
    mkdir -p /container/data/argus && \
    cp -R config.yml.example /container/data/argus && \
    chown -R argus:argus /container/data/argus && \
    nfx build log add "Release Argus" "${ARGUS_VERSION}" "${ARGUS_REPO_URL}" && \
    nfx package remove \
                    ARGUS_BUILD_DEPS \
                    && \
    nfx package cleanup && \
    nfx build sbom snapshot

COPY rootfs /

