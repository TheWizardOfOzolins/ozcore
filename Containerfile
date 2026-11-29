# Image variant: hci or minimal (selects the uCore base image and which variant layer build.sh applies)
ARG VARIANT=hci

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files
COPY cosign.pub /system_files/common/etc/pki/containers/ozcore.pub
## cosign is only needed at build time, to verify signed upstream release artifacts
COPY --from=ghcr.io/sigstore/cosign/cosign:v3.1.6@sha256:7d08ec40d6f6fd9ced81a498c367ee6d4dd90d73218f58a791f78661bdbef769 /ko-app/cosign /tools/cosign

# Base Images
## One stage per variant so Renovate can pin and bump each digest independently;
## only the stage selected by VARIANT is pulled and built
FROM ghcr.io/ublue-os/ucore-hci:stable@sha256:fc45202ebb28bece614a7e63d8ec37e36e6023728dfdb95fbd0f2c684adc6c2d AS base-hci
FROM ghcr.io/ublue-os/ucore-minimal:stable@sha256:10ddc9e9019b8ba215ef8694365d01b6ce901ef96d96cfc3141d859c3a46856b AS base-minimal

FROM base-${VARIANT}
ARG VARIANT

## Other possible base images include:
# FROM ghcr.io/ublue-os/bazzite:latest
# FROM ghcr.io/ublue-os/bluefin-nvidia:stable
# 
# ... and so on, here are more base images
# Universal Blue Images: https://github.com/orgs/ublue-os/packages
# Fedora base image: quay.io/fedora/fedora-bootc:41
# CentOS base images: quay.io/centos-bootc/centos-bootc:stream10

### MODIFICATIONS
## build.sh applies the shared layer, then the variant layer:
##   build_files/common/*.sh + system_files/common/     -> every image
##   build_files/${VARIANT}/*.sh + system_files/${VARIANT}/ -> that image only

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    VARIANT=${VARIANT} /ctx/build.sh
    
### LINTING
## Verify final image and contents are correct.
RUN bootc container lint