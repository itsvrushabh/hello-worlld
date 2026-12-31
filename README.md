# hello-worlld

Simple HTTP/1.1 web app and hello-world example written in [Blood](https://github.com/anomalyco/blood) (`0.0.28`), built and tested inside Docker with no host Blood install required.

## Structure

- `package.blood` — package manifest (`hello_web.main` default entry)
- `main.blood` — pure `std` HTTP/1.1 web server (`/`, `/health`, `/api/hello?name=...&style=friendly|formal`), reusing `hello_example`
- `examples/hello.blood` — idiomatic Blood hello-world CLI showing enums, `Option`, capabilities (`needs`/`fails`), and swappable `std.sys.Stdio.Capture` in tests
- `Dockerfile` — multi-stage build (`blood-toolchain`, `builder`, `test`, `runtime`)
- `docker-compose.yaml` — runs the web app (`web`) and tests (`test` profile)
- `.github/workflows/test.yml` — CI check, lint, test, build, and Docker image build

## Run the web app

```sh
docker compose up --build -d web
curl http://localhost:8080/health
curl "http://localhost:8080/api/hello?name=Blood"
curl "http://localhost:8080/api/hello?name=Ada&style=formal"
```

Stop it:

```sh
docker compose down
```

## Run tests and the hello-world example in Docker

```sh
docker compose --profile test run --rm --build test
docker run --rm -e XDG_CACHE_HOME=/tmp/blood-cache hello-worlld-test blood run hello_example.main -- Blood
docker run --rm -e XDG_CACHE_HOME=/tmp/blood-cache hello-worlld-test blood run hello_example.main -- --formal Ada
```
