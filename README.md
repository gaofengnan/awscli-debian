![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/awscli-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/awscli-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/awscli-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/awscli-debian)

<h1>
   <p align="center">
     <a href="https://github.com/aws/aws-cli"><img src="https://github.com/dariogriffo/awscli-debian/blob/main/awscli-logo.svg" alt="AWS CLI" width="128" style="margin-right: 20px"></a>
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/awscli-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>AWS CLI v2 for Debian
   </p>
</h1>
<p align="center">
 The current AWS CLI v2, upgraded through apt.
</p>

# AWS CLI v2 for Debian

This repository contains build scripts to produce the _unofficial_ Debian and
Ubuntu packages (.deb) for [AWS CLI v2](https://github.com/aws/aws-cli)
hosted at [deb.griffo.io](https://deb.griffo.io)

The AWS CLI is the unified command line interface to Amazon Web Services: the
low-level commands for every service API, plus higher-level ones such as
`aws s3 cp` and `aws s3 sync`. AWS releases a new version several times a
week; Debian and Ubuntu ship versions that are months behind (Debian trixie
has 2.23, Ubuntu noble has none at all, jammy has v1).

**The package is `awscli` and the commands are `aws` and `aws_completer`.**
It keeps the name Debian and Ubuntu use, so if you have the archive's
`awscli` installed, `apt upgrade` replaces it with this one. Nothing that
depends on `awscli` breaks. The files the archive package puts on your
system are in the same places:

| Path | Notes |
|------|-------|
| `/usr/bin/aws` | the command |
| `/usr/libexec/aws_completer` | the completer, where Debian's package has it |
| `/usr/bin/aws_completer` | also on `PATH`, as with AWS's own installer and Ubuntu jammy's v1 package |
| `/usr/share/bash-completion/completions/aws` | bash completion, same content as Debian's |
| `/usr/share/zsh/vendor-completions/_aws` | zsh completion, same content as Debian's |
| `/usr/lib/awscli/` | AWS's self-contained bundle (it brings its own Python) |

The one difference: Debian's package installs AWS CLI as a Python module
(`/usr/lib/python3/dist-packages/awscli`) running on the system's Python.
This package installs AWS's own frozen build instead, so a Python script that
does `import awscli` with the system Python no longer finds it. No package in
Debian or Ubuntu does that.

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures:
- amd64 (x86_64) - All distributions
- arm64 (aarch64) - All distributions

AWS only publishes Linux builds for these two architectures (glibc 2.17 on
both), so there are no i386, armhf or riscv64 packages.

One package per architecture is built and shared by every suite
(`awscli_<version>-<build>~griffo_<arch>.deb`). It installs AWS's official
bundle (`awscli-exe-linux-<arch>-<version>.zip`, the same one AWS's install
guide uses) unchanged. AWS's `install` script would put it in
`/usr/local/aws-cli` with links in `/usr/local/bin`; here it goes to
`/usr/lib/awscli` with links in `/usr/bin` and `/usr/libexec`. On Ubuntu
jammy this replaces the archive's AWS CLI v1 with v2: see AWS's
[migration guide](https://docs.aws.amazon.com/cli/latest/userguide/cliv2-migration.html).

**Every download is verified first.** AWS signs each bundle with its "AWS CLI
Team" PGP key (fingerprint `FB5D B77F D5C1 18B8 0511 ADA8 A631 0ACC 4672
475C`, published in the
[install guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)).
The key is pinned in `debian/upstream/signing-key.asc`. Both the binary build
and the source package check each zip's `.sig` against it and refuse to
package anything that doesn't verify.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the AWS CLI source code, see
[aws/aws-cli](https://github.com/aws/aws-cli).

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-awscli-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-awscli-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/awscli-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y awscli
```

If you installed AWS CLI with AWS's own `install` script before, remove that
copy so it doesn't shadow this one on your `PATH` (`/usr/local/bin` comes
first):

```sh
sudo rm -rf /usr/local/aws-cli /usr/local/bin/aws /usr/local/bin/aws_completer
```

### Manual Installation

1. Download the .deb package for your architecture from
   the [Releases](https://github.com/dariogriffo/awscli-debian/releases) page.
2. Install it with apt, so the dependencies are pulled in.

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

The build needs `gpg` and `unzip` (to verify and unpack AWS's bundles) and Docker.

### Build for single architecture
```sh
./build.sh <awscli_version> <build_version> <architecture>
# Example: ./build.sh 2.44.8 1 arm64
```

### Build for all architectures
```sh
./build.sh <awscli_version> <build_version> all
# Example: ./build.sh 2.44.8 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64)

## Disclaimer

- This repo is not open for issues related to AWS CLI. This repo is only for _unofficial_ Debian packaging.
- Amazon Web Services, AWS and the AWS CLI are trademarks of Amazon.com, Inc. or its affiliates. This project is not affiliated with or endorsed by Amazon.
