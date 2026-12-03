{ pkgs, ... }:

{
  environment.systemPackages = (with pkgs; [
    go

    gcc
    gnumake
    cmake

    yarn
    nodejs
    node-gyp
  ]) ++ (with pkgs.python313Packages; [
    python
    virtualenv
    uv
  ]);
}
