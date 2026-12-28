#!/usr/bin/env bash

# Pre-analyzer prep for natrium.
#
# Makes JDK 17 and JDK 21 available to the ORT container. Gradle asks for
# them: the modules through `kotlin { jvmToolchain(...) }`, the Gradle
# daemon through gradle/gradle-daemon-jvm.properties. Without a matching
# JDK, Gradle calls foojay-resolver to download one, and the foojay plugin
# crashes in Gradle 9.2.1 on `JvmVendorSpec.IBM_SEMERU` (API mismatch).
#
# If a JDK is missing, ORT cannot resolve the dependencies and analyzes
# nothing, without failing the check. When the build moves to another
# Java version, add it to JDK_VERSIONS.
#
# Workaround: copy the JDKs from the GitHub runner host into $HOME (which
# the ORT container bind-mounts), point Gradle at them via
# gradle.properties, and disable auto-download so foojay is never invoked.

set -euxo pipefail

JDK_VERSIONS=(17 21)

# GitHub-hosted runners pre-install Temurin JDKs at /usr/lib/jvm/.
# The ORT container only mounts $HOME, so copy them into $HOME first.
# -L copies the files behind symlinks: the CA certificates are a link into
# /etc/ssl, which is broken in the container, and every HTTPS request of
# Gradle would fail.

mkdir -p "$HOME/.jdks"
JDK_PATHS=""
for version in "${JDK_VERSIONS[@]}"; do
  target="$HOME/.jdks/temurin-$version"
  cp -aL "/usr/lib/jvm/temurin-$version-jdk-amd64" "$target"
  JDK_PATHS="${JDK_PATHS:+$JDK_PATHS,}$target"
done

# Tell Gradle where to find the toolchains and disable auto-download
# (auto-download triggers the foojay-resolver crash).

mkdir -p "$HOME/.gradle"
cat >> "$HOME/.gradle/gradle.properties" <<EOF
org.gradle.java.installations.paths=$JDK_PATHS
org.gradle.java.installations.auto-download=false
EOF

echo "Gradle toolchain config:"
cat "$HOME/.gradle/gradle.properties"
