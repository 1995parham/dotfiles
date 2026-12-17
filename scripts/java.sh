#!/usr/bin/env bash

usage() {
    echo -n -e "queen needs spark, spark needs java"

    # shellcheck disable=1004,2016
    echo '
   _
  (_) __ ___   ____ _
  | |/ _` \ \ / / _` |
  | | (_| |\ V / (_| |
 _/ |\__,_| \_/ \__,_|
|__/
  '
}

main_apt() {
    require_apt openjdk-21-jdk

    msg "install scala because of the queen"
    require_apt ca-certificates curl gnupg
    require_apt_repo sbt \
        "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x2EE0EA64E40A89B84B2DF73499E82A75642AC823" \
        https://repo.scala-sbt.org/scalasbt/debian all
    require_apt sbt
}

main_pacman() {
    require_pacman jdk21-openjdk gradle maven
    msg "install scala because of the queen"
    require_pacman sbt
}

main_brew() {
    msg "install scala because of the queen"
    # zsh/zshrc and bash/bashrc put openjdk@21 on the PATH when it is installed
    require_brew openjdk@21 sbt gradle
}

main() {
    require_mason jdtls
}
