# <img src="https://raw.githubusercontent.com/copier-org/copier/refs/heads/master/img/logo.svg" height="28" alt=""> copier-python

Create a typed Python 3.14+ package with [Copier](https://copier.readthedocs.io/) and [uv](https://docs.astral.sh/uv/). This standalone [template](template/) sets up a `src/` layout, Git-based versioning, local linting and type checking, Nox test and benchmark sessions, Zensical API documentation, and GitHub Actions for tests, benchmarks, documentation, and PyPI releases.

## Create a package

You'll need Git, Copier, [uv](https://docs.astral.sh/uv/) (which downloads Python 3.14+ automatically), Bash, GNU coreutils (on `PATH` as `realpath` and `rm`), [ripgrep](https://github.com/BurntSushi/ripgrep), and the [GitHub CLI](https://cli.github.com/). Sign in once with `gh auth login` and install [gh-actions-lock](https://github.com/github/gh-actions-lock):

```bash
gh extension install github/gh-actions-lock
```

> [!IMPORTANT]
> `--trust` lets Copier run two post-copy tasks on both copy and recopy: [cleanup](tasks/cleanup.sh) removes obsolete `@generated` files owned by `copier-python` (skipping nested Git repositories and Copier projects), and `gh actions-lock` refreshes action pins across **all** workflows in the destination repository.

Create a repository and apply the latest tagged release. The example below uses owner `liblaf`, repository `grapes`, and the [default package names](#package-naming).

```bash
git init --initial-branch=main grapes
cd grapes
copier copy --trust gh:liblaf/copier-python .
uv sync
```

`uv sync` creates `.venv`, installs all dependency groups (`ci`, `docs`, `lint`, `test`), installs your package in editable mode, and generates `uv.lock`. Verify that the package imports and picks up its Git-derived version:

```bash
uv run python -c 'import liblaf.grapes; print(liblaf.grapes.__version__)'
```

Commit `uv.lock`, `.github/workflows/actions.lock`, and `.config/copier/.copier-answers.python.yaml` with the generated files. Leave `_version.py` untracked; Hatchling generates it from Git via `hatch-vcs` and `.gitignore` already excludes it.

If you use [mise](https://mise.jdx.dev/), the [included configuration](template/.config/mise/conf.d/50-python.toml) automatically activates the `uv` virtual environment, runs `uv sync` on directory enter, and defines tasks for linting, documentation, and dependency upgrades (`lint` and `upgrade` also require [Tombi](https://tombi-toml.github.io/tombi/)).

### Package naming

Copier asks for a project title, public author name and email, and GitHub owner and repository. The GitHub owner becomes the default `namespace`; clear it for a top-level import. Copier pre-fills defaults for the remaining prompts from your answers.

| [Prompt](copier.yaml) | Meaning | Namespaced | Top-level |
| --- | --- | --- | --- |
| `github_repo` | Repository name without the owner | `grapes` | `melon` |
| `namespace` | Import prefix | `liblaf` | Leave empty |
| `distribution_name` | Package name passed to `uv add` or `pip install` | `liblaf-grapes` | `melon` |
| `import_name` | Module name after `import` | `liblaf.grapes` | `melon` |
| `package_dir` | Folder under `src/` containing `__init__.py` | `liblaf/grapes` | `melon` |
| `wheel_package_dir` | Top-level folder under `src/` packaged in the wheel | `liblaf` | `melon` |

## Develop and test

Write package code under `src/liblaf/grapes/`, and add tests under `tests/` and benchmarks under `benches/`. Edit [`README.md`](template/README.md.jinja) for the PyPI project description and [`docs/README.md`](template/docs/README.md.jinja) for the documentation homepage.

| Task | Command |
| --- | --- |
| Lint and format Python code | `uv run ruff check` and `uv run ruff format` |
| Check types | `uv run ty check` |
| Check for import cycles | `uv run lint-imports` |
| Run tests in the active environment | `uv run pytest` |
| Run the full test matrix with coverage | `uv run nox` |
| Run CodSpeed benchmarks | `uv run nox --tags bench` |
| Preview the documentation locally | `uv run zensical serve` |
| Build the docs and API reference in `site/` | `uv run zensical build` |
| Build the wheel and source distribution in `dist/` | `uv build` |

Key defaults configured in [`pyproject.toml`](template/pyproject.toml.jinja), [`.config/ruff.toml`](template/.config/ruff.toml), [`noxfile.py`](template/noxfile.py), and [`zensical.toml`](template/zensical.toml.jinja):

- **Testing**: `pytest` treats warnings as errors, runs doctests in `src/`, and shuffles test order with `pytest-randomly`. Nox reads Python versions from your `pyproject.toml` classifiers (`3.14` and `3.15` by default), runs each with branch coverage against both `highest` and `lowest-direct` dependency resolutions, and accepts empty test and benchmark runs so new projects pass immediately.
- **Static checks**: Ruff enables all rules with curated ignores, Google-style docstrings, and docstring code formatting. `ty` enables strict type checks, and `import-linter` enforces acyclic sibling imports.
- **Documentation**: Zensical builds in strict mode and automatically generates API reference pages from `src/` via `api-autonav` and `mkdocstrings`.

## CI and publishing

The template generates four GitHub Actions workflows plus a [Read the Docs configuration](template/.readthedocs.yaml):

- **Tests** ([`python-test.yaml`](template/.github/workflows/python-test.yaml)): Runs the Nox test matrix on pushes and pull requests to `main`, uploading coverage and JUnit test results to [Codecov](https://codecov.io/) via OIDC (connect the repository on Codecov to record reports).
- **Benchmarks** ([`python-bench.yaml`](template/.github/workflows/python-bench.yaml)): Runs `nox --tags bench` on pushes and pull requests to `main` using [CodSpeed](https://codspeed.io/) in `simulation` and `memory` modes (install the CodSpeed GitHub App to record results).
- **Documentation** ([`python-docs.yaml`](template/.github/workflows/python-docs.yaml)): Builds the Zensical site on pull requests targeting `main` and deploys to **GitHub Pages** on pushes to `main`. In your repository's **Settings → Pages**, set the source to **GitHub Actions** (required even for pull-request builds). For **Read the Docs**, [import the repository](https://app.readthedocs.org/dashboard/import/) to use `.readthedocs.yaml`.
- **Releases** ([`python-release.yaml`](template/.github/workflows/python-release.yaml)): Triggered when you publish a GitHub Release; the release tag (for example, `v0.1.0`) sets the package version via `hatch-vcs`. The workflow builds and inspects the wheel and source distribution with GitHub build provenance attestation, publishes to **PyPI**, and uploads the distributions as release assets (which requires mutable releases). Before your first release, review the default metadata in `pyproject.toml` (including `license = "MIT"` and project URLs), add a `LICENSE` file, and configure [Trusted Publishing](https://docs.pypi.org/trusted-publishers/) on PyPI for your repository with workflow `python-release.yaml` and environment `pypi`.

Linting and type checking run locally rather than in these workflows. For CI linting, repository hygiene, and automated release pull requests and GitHub Releases, pair this template with [copier-shared](https://github.com/liblaf/copier-shared) and [copier-release](https://github.com/liblaf/copier-release).

## Refresh an existing project

Start with a clean working tree. From the project root, reapply the latest tagged release using your saved answers:

```bash
copier recopy --trust --skip-answered --overwrite --answers-file .config/copier/.copier-answers.python.yaml
```

Review the diff for removed files, workflow updates, and refreshed action pins. Omit `--skip-answered` to revise earlier answers, or omit `--overwrite` to confirm each modified file interactively.

Template-managed files outside `_skip_if_exists` (such as `.config/ruff.toml`, `.config/mise/conf.d/50-python.toml`, `.readthedocs.yaml`, and `.github/workflows/python-*.yaml`) update on recopy and carry an `@generated` header so cleanup can remove obsolete ones. The [skip rules](copier.yaml) preserve user-owned files—`.gitignore`, `.vscode/settings.json`, `README.md`, `noxfile.py`, `pyproject.toml`, `zensical.toml`, and existing files under `docs/` and `src/`—so merge upstream changes to those manually.
