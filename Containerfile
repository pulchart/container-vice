# Image with VICE for tests without a window, see README.md

# renovate: datasource=endoflife-date depName=fedora
ARG FEDORA_VERSION=45
ARG VICE_REPO=https://github.com/pulchart/vice.git
# renovate: datasource=git-refs depName=https://github.com/pulchart/vice currentValue=jpu
ARG VICE_COMMIT=2839f702db50d44e1e4175b13aed839132c0e505

# the VICE source; podman build --build-context vice-source=<dir> takes
# <dir>/src instead
FROM registry.fedoraproject.org/fedora:${FEDORA_VERSION} AS vice-source

ARG VICE_REPO
ARG VICE_COMMIT
# hadolint ignore=DL3041
RUN dnf install -y git-core \
    && dnf clean all \
    && git clone -q "$VICE_REPO" /src \
    && git -C /src checkout -q "$VICE_COMMIT"


FROM registry.fedoraproject.org/fedora:${FEDORA_VERSION} AS build

# hadolint ignore=DL3041
RUN dnf install -y --setopt=install_weak_deps=False \
        gcc gcc-c++ make autoconf automake libtool flex bison byacc dos2unix xa texinfo perl file which \
        diffutils findutils pkgconf-pkg-config zlib-devel libpng-devel \
    && dnf clean all

COPY --from=vice-source /src/vice /src/vice
WORKDIR /src/vice
RUN ./autogen.sh \
    && ./configure --prefix=/opt/vice --enable-headlessui --without-pulse --without-alsa --without-libcurl \
        --disable-arch --disable-html-docs --disable-pdf-docs \
    && make -j"$(nproc)" \
    && make install-strip \
    && rm -rf /opt/vice/share/doc /opt/vice/share/icons /opt/vice/share/info \
    && install -D -m 644 -t /opt/vice/share/licenses COPYING


FROM registry.fedoraproject.org/fedora-minimal:${FEDORA_VERSION} AS vice

# xa, dosfstools, mtools and Python make the test programs and the SD cards
# hadolint ignore=DL3041
RUN dnf install -y --setopt=install_weak_deps=False \
        libpng zlib-ng-compat libstdc++ libgomp python3 xa dosfstools mtools util-linux \
    && dnf clean all
COPY --from=build /opt/vice /opt/vice
ENV PATH=/opt/vice/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin
# the base image names itself here
LABEL org.opencontainers.image.title="vice" \
      org.opencontainers.image.source="https://github.com/pulchart/container-vice" \
      org.opencontainers.image.url="https://github.com/pulchart/container-vice" \
      org.opencontainers.image.vendor="pulchart" \
      org.opencontainers.image.licenses="NOASSERTION"


# the tests of the VICE fork in the finished image, not a part of it
FROM vice AS test

# hadolint ignore=DL3041
RUN dnf install -y make && dnf clean all
COPY --from=vice-source /src/Makefile /src/Containerfile /src/
COPY --from=vice-source /src/tests /src/tests
WORKDIR /src
RUN make obj/firmware \
    && VICE_BIN=/opt/vice/bin python3 -B -m unittest discover -v -s tests
