# colab-blood

Native, zero-slop Google Colab CLI written in **Blood 0.0.26** using Ports & Adapters (`service` + `layer`), sharing existing OS keyring credentials (`google-colab-cli` / `oauth_token`) and `~/.config/colab-cli/{settings,sessions}.json`.

> **Status:** Early alpha / work in progress. Tested live on Linux x86_64 against Google Colab Public API, Jupyter WebSockets, and streaming `/files/` downloads on both Pure Blood TLS 1.3 and OpenSSL 3.0+ TLS 1.3. Browser OAuth login flow (`colab login`) and full-duplex interactive SSH proxy are not yet complete — authenticate once with `google-colab-cli` and `colab-blood` reuses and refreshes the OS keyring token directly.

## Architecture (Ports & Adapters)

Every command (`whoami`, `usage`, `specs`, `sessions`, `status`, `new`, `stop`, `exec`, `run`, `ls`, `download`, `upload`, `rm`, `ssh`) runs strictly against two service ports:
- `colab_blood.Transport` — REST JSON, streaming `/files/` downloads (1 MiB chunks + on-the-fly SHA-256 + atomic rename), and RFC 6455 `wss://` WebSockets
- `colab_blood.SecretStore` — OS keyring (`secret-tool`) or in-memory test store

`Transport.Live` runs all HTTP/1.1 streaming (`http.HttpStream`) and WebSockets (`http.WsClient`) over Blood's `service http.Tls`, making the TLS backend a single composition-root `provide` swap:

| Flag / Env | Option | TLS Backend |
|---|---|---|
| `--transport=pure` *(default)* | Option B | `http.tls.Live` — 100% pure Blood TLS 1.3 (zero C code executed) |
| `--transport=openssl` | Option A | `tls.openssl.Sys` + `tls.openssl.Live` + `OpenSslHttpTls` — OpenSSL 3.0+ TLS 1.3 (`libssl`/`libcrypto`) |
| `blood test` | Test Double | `Transport.Stub` + `SecretStore.Memory` + `std.sys.MemFs` (zero network) |

Override via `--transport=pure|openssl` or `COLAB_BLOOD_TRANSPORT=openssl`.

## Build & Test

```sh
export PATH="$HOME/.blood/toolchains/v0.0.26:$PATH"
blood test
blood check
blood build colab_blood.main -o target/colab-blood
```

## Usage

```sh
./target/colab-blood whoami
./target/colab-blood --transport=openssl usage
./target/colab-blood specs
./target/colab-blood new --gpu L4 -s train1
./target/colab-blood exec -s train1 "import torch; print(torch.cuda.get_device_name(0))"
./target/colab-blood download -s train1 /content/model.gguf ./model.gguf
./target/colab-blood stop --all
```

## License

MIT — see [LICENSE](LICENSE).

