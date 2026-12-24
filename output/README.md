<div align="center">

# AWS CLI v2

> Fork of [dariogriffo/awscli-debian](https://github.com/dariogriffo/awscli-debian) (MIT); the original packaging is by Dario Griffo. Served at [deb.gaofn.xyz](https://deb.gaofn.xyz) for Debian 12 (bookworm) and 13 (trixie).

**Universal Command Line Interface for Amazon Web Services**

![GitHub License](https://img.shields.io/github/license/aws/aws-cli)

</div>

## About

The AWS CLI is a unified tool to manage your AWS services from the command
line: the low-level commands for every service API, plus higher-level ones
such as `aws s3 cp` and `aws s3 sync`.

**The commands are `aws` and `aws_completer`.** This package installs AWS's
own self-contained build (it brings its own Python) in `/usr/lib/awscli`,
with `/usr/bin/aws`, `/usr/libexec/aws_completer` and `/usr/bin/aws_completer`
linking into it. Bash and zsh completions are set up for you.

Get started with `aws configure` (or `aws configure sso`), then try
`aws sts get-caller-identity`.

The licences of the components AWS bundles are in
`/usr/share/doc/awscli/THIRD_PARTY_LICENSES`.

**[Read the documentation](https://docs.aws.amazon.com/cli/latest/userguide/)**
