<a id="readme-top"></a>
<div align="center">
<a href="https://github.com/dev-centr/libequivalence/graphs/contributors"><img src="https://img.shields.io/github/contributors/dev-centr/libequivalence.svg?style=for-the-badge" alt="Contributors"></a>
<a href="https://github.com/dev-centr/libequivalence/network/members"><img src="https://img.shields.io/github/forks/dev-centr/libequivalence.svg?style=for-the-badge" alt="Forks"></a>
<a href="https://github.com/dev-centr/libequivalence/stargazers"><img src="https://img.shields.io/github/stars/dev-centr/libequivalence.svg?style=for-the-badge" alt="Stars"></a>
<a href="https://github.com/dev-centr/libequivalence/issues"><img src="https://img.shields.io/github/issues/dev-centr/libequivalence.svg?style=for-the-badge" alt="Issues"></a>
<a href="https://github.com/dev-centr/libequivalence/blob/main/LICENSE"><img src="https://img.shields.io/github/license/dev-centr/libequivalence.svg?style=for-the-badge" alt="License"></a>
<a href="https://github.com/dev-centr/libequivalence/actions/workflows/ci.yml"><img src="https://github.com/dev-centr/libequivalence/actions/workflows/ci.yml/badge.svg" alt="Build status"></a>
<br />
<h3 align="center">libequivalence</h3>
<p align="center">
D library: rule engine for the Equivalence Engine.<br />
<a href="https://code.dlang.org/packages/libequivalence"><strong>code.dlang.org »</strong></a><br /><br />
<a href="https://github.com/dev-centr/libequivalence/issues">Report Bug</a>
&middot;
<a href="https://github.com/dev-centr/libequivalence/issues">Request Feature</a>
</p>
</div>


## About The Project

SDL-driven rule loading and application for the [Equivalence Engine](https://github.com/dev-centr/equivalence-engine).

`equivalence.cli` can **pick one** install method (`resolveCliInstall`) or **list all** methods a host can run (`listCliInstalls`). Filter by OS family, package managers, `format`, and `runtime`. Do not encode a shell in the context path.

[back to top](#readme-top)

## Installation

### Use in DUB

DUB 1.41 and newer require a **commit hash** (not only a semver tag) in the `version` field when using `repository`. Pin the revision you want (for example the commit that `v1.0.0` points to):

[dub.sdl]
```
dependency "libequivalence" version="6e1706e6fd2db5e1fcd6b29106d92566af1bff95" repository="git+https://github.com/dev-centr/libequivalence.git"
```

Git tags such as `v1.0.0` / `1.0.0` are still useful for human-readable releases; bump the hash in dependents when you tag a new library version.

### Publish on code.dlang.org

The registry does not receive uploads from your PC. You **register** the Git repo once; **versions** come from **git tags** (`v1.2.3` style).

. Create an account: [code.dlang.org/register](https://code.dlang.org/register).
. Log in and **register** the package with your Git host user/org and repo name.
. Ensure `dub.json` has sensible `description`, `license`, `authors`, and `dependencies`.
. Cut releases with tags named like `v1.0.1` (semver). The registry polls Git periodically (~30 minutes).
. After the first successful crawl, dependents can use `dependency "libequivalence" version="~>1.0.0"`.

Official overview: [Publishing packages — DUB documentation](https://dub.pm/dub-guide/publishing/).

[back to top](#readme-top)

## License

Distributed under the Boost Software License 1.0. See [LICENSE](LICENSE).

[back to top](#readme-top)

## Contact

DevCentr.org — support@devcentr.org

* Project: https://github.com/dev-centr/libequivalence
* Site: https://devcentr.org

[back to top](#readme-top)
