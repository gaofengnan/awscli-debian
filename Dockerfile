FROM debian:bookworm

ARG awscli_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG AWSCLI_RELEASE
ARG AWSCLI_DEPENDS

RUN mkdir -p /output/DEBIAN

# AWS's frozen bundle (Python runtime, awscli, its libraries), verified and
# extracted by build_debian.sh. AWS's installer copies aws/dist to
# /usr/local/aws-cli/v2/<ver>/dist and symlinks the two commands; here it goes
# to /usr/lib/awscli with the commands where Debian's own awscli has them.
COPY ${AWSCLI_RELEASE}/aws/dist /output/usr/lib/awscli/
RUN mkdir -p /output/usr/bin /output/usr/libexec \
    && ln -s ../lib/awscli/aws /output/usr/bin/aws \
    && ln -s ../lib/awscli/aws_completer /output/usr/libexec/aws_completer \
    && ln -s ../lib/awscli/aws_completer /output/usr/bin/aws_completer

# Shell completions, byte for byte as in Debian's awscli
RUN mkdir -p /output/usr/share/bash-completion/completions /output/usr/share/zsh/vendor-completions \
    && printf 'complete -C /usr/libexec/aws_completer aws\n' \
         > /output/usr/share/bash-completion/completions/aws \
    && printf '#compdef aws\n\nautoload -Uz bashcompinit\nbashcompinit -i\n\ncomplete -C /usr/libexec/aws_completer aws\n' \
         > /output/usr/share/zsh/vendor-completions/_aws

RUN mkdir -p /output/usr/share/doc/awscli
COPY ${AWSCLI_RELEASE}/aws/THIRD_PARTY_LICENSES /output/usr/share/doc/awscli/
COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/awscli/
COPY output/changelog.Debian /output/usr/share/doc/awscli/
COPY output/README.md /output/usr/share/doc/awscli/

RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/awscli/changelog.Debian
RUN sed -i "s/awscli_VERSION/$awscli_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control
RUN sed -i "s/AWSCLI_DEPENDS/$AWSCLI_DEPENDS/" /output/DEBIAN/control

# COPY keeps the host's file modes (a 002 umask gives group-writable files);
# u=rwX keeps the executables in the bundle executable
RUN chmod -R u=rwX,go=rX /output \
    && chmod 755 /output/usr/lib/awscli/aws /output/usr/lib/awscli/aws_completer /output/DEBIAN/postinst

RUN dpkg-deb -Zxz --build /output /awscli_${FULL_VERSION}.deb
