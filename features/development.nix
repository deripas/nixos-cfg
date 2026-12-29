{ pkgs, ... }:

{
  environment.systemPackages = (with pkgs; [
    go
    #jetbrains.jdk-21
    maven
    gcc
    gnumake
    cmake

    yarn
    nodejs
    node-gyp

    android-tools
  ]) ++ (with pkgs.python313Packages; [
    python
    virtualenv
    uv
  ]);

}
