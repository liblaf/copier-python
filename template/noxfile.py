import nox

nox.options.default_venv_backend = "uv"
nox.options.reuse_existing_virtualenvs = True
PYTHON_VERSIONS = nox.project.python_versions(nox.project.load_toml())


def _pytest(s: nox.Session, *args: str, resolution: str) -> None:
    s.install(
        "--exact",
        "--strict",
        "--editable",
        ".",
        "--group",
        "test",
        env={"UV_RESOLUTION": resolution},
    )
    s.run("pytest", *args, *s.posargs, success_codes=[0, 5])


@nox.session(tags=["bench"], default=False)
def bench(s: nox.Session) -> None:
    _pytest(s, "--codspeed", resolution="highest")


@nox.session(python=PYTHON_VERSIONS, tags=["test"])
@nox.parametrize(
    "resolution",
    [
        nox.param("highest", id="highest", tags=["highest"]),
        nox.param("lowest-direct", id="lowest-direct", tags=["lowest-direct"]),
    ],
)
def test(s: nox.Session, resolution: str) -> None:
    _pytest(s, "--cov", resolution=resolution)
