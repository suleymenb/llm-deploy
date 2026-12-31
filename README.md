# llm-deploy

Turn a Linux server into a private LLM server. Run this on the server itself:

```bash
curl -fsSL https://raw.githubusercontent.com/suleymenb/llm-deploy/main/install.sh | sudo bash
```

It installs Ansible, checks RAM, GPU and disk, downloads the best model that fits, and starts it as a service with a built-in chat page and an OpenAI-compatible API.

**Needs:** systemd, x86-64 or ARM64, 6 GB RAM and 8 GB free disk. NVIDIA GPUs need their driver installed first.

## Use it

```bash
sudo cat /opt/llm/api-key                  # your API key
ssh -L 8080:127.0.0.1:8080 user@server     # run on your own computer, then open http://localhost:8080
```

The server only listens on itself by default. To open it to your network, add `-s -- -e llm_host=0.0.0.0` after `bash`. Traffic is not encrypted, so put HTTPS in front of it before exposing it to the internet.

## What gets installed

| Machine | Model |
|---|---|
| 6-13 GB RAM | NeoHorse 4B |
| 14 GB RAM or more | Qwen4 35B, 1-bit to 4-bit |
| 34 GB VRAM or more | Qwen4 35B, 6-bit or 8-bit |

RAM and VRAM are combined when the model does not fit on the GPU. These are [abliterated](https://huggingface.co/huihui-ai) models: most refusals are removed and there are no safety guarantees.

## Options

Add after `bash -s --`, for example `-e llm_port=9000`.

| Option | Default |
|---|---|
| `llm_model` | `auto`, or an id from [models.yml](models.yml) |
| `llm_context` | `auto`, or a number of tokens |
| `llm_host` | `127.0.0.1` |
| `llm_port` | `8080` |

Run the command again to update or change options. Options are not remembered, so pass them each time.

```bash
sudo systemctl status llm      # status
sudo journalctl -u llm -f      # logs
```

Remove everything:

```bash
sudo systemctl disable --now llm; sudo rm -rf /opt/llm /etc/systemd/system/llm.service; sudo userdel llm
```
