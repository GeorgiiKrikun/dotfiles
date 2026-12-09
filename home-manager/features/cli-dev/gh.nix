{
    # gh is installed by cli-dev/dev.nix. Signing it in cannot happen during the
    # build: a token in the Nix store would be world-readable, and the secrets
    # store lives outside this flake. `just switch` runs `secrets/just login`
    # afterwards, which feeds github_token to `gh auth login --with-token`.
}
