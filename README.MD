# ReSIDE

[![Release v0.0.3](https://img.shields.io/badge/release-v0.0.3-2563eb)](https://github.com/requorum/reside/releases/tag/v0.0.3)
[![Docker Linux amd64](https://img.shields.io/badge/Docker-linux%2Famd64-2496ed)](https://github.com/requorum/reside/pkgs/container/reside)
[![Windows x64](https://img.shields.io/badge/Windows-x64-2563eb)](https://github.com/requorum/reside/releases/tag/v0.0.3)
[![Installation guides](https://img.shields.io/badge/guides-RU%20%7C%20EN%20%7C%20TR-475569)](#installation)
[![Report a bug](https://img.shields.io/badge/issues-report%20a%20bug-a61b29)](https://github.com/requorum/reside/issues/new?template=bug_report.md)

Run ReSIDE Server with Docker or a native binary. Connect to your server and configure it in the [ReSIDE web client](https://do.re-side.dev). Manage devices and hero slots in the [account portal](https://lk.re-side.dev) using Discord sign-in.

## Installation

[Русский](README.RU.MD) · [English](README.EN.MD) · [Türkçe](README.TR.MD)

## Downloads

[![Latest release downloads](https://img.shields.io/github/downloads/requorum/reside/latest/total)](https://github.com/requorum/reside/releases/latest)

| File | Use | Latest downloads |
|---|---|---:|
| [`reside-docker-amd64.tar.gz`](https://github.com/requorum/reside/releases/latest/download/reside-docker-amd64.tar.gz) | Load the Linux AMD64 Docker image from an archive | ![Downloads for reside-docker-amd64.tar.gz](https://img.shields.io/github/downloads/requorum/reside/latest/reside-docker-amd64.tar.gz?label=downloads) |
| [`reside-server`](https://github.com/requorum/reside/releases/latest/download/reside-server) | Run the Linux AMD64 server directly | ![Downloads for reside-server](https://img.shields.io/github/downloads/requorum/reside/latest/reside-server?label=downloads) |
| [`reside-server.exe`](https://github.com/requorum/reside/releases/latest/download/reside-server.exe) | Run the Windows x64 server directly | ![Downloads for reside-server.exe](https://img.shields.io/github/downloads/requorum/reside/latest/reside-server.exe?label=downloads) |
| [`reside-remote.exe`](https://github.com/requorum/reside/releases/latest/download/reside-remote.exe) | Solve CAPTCHAs only (Windows) | ![Downloads for reside-remote.exe](https://img.shields.io/github/downloads/requorum/reside/latest/reside-remote.exe?label=downloads) |
| [`reside-client.exe`](https://github.com/requorum/reside/releases/latest/download/reside-client.exe) | Use the Windows desktop client (license required) | ![Downloads for reside-client.exe](https://img.shields.io/github/downloads/requorum/reside/latest/reside-client.exe?label=downloads) |
| [`browser-extension.zip`](https://github.com/requorum/reside/releases/latest/download/browser-extension.zip) | Install the optional browser extension | ![Downloads for browser-extension.zip](https://img.shields.io/github/downloads/requorum/reside/latest/browser-extension.zip?label=downloads) |

[Open release v0.0.3](https://github.com/requorum/reside/releases/tag/v0.0.3) · [All releases](https://github.com/requorum/reside/releases)

## Files in this repository

| File | Purpose |
|---|---|
| [install.sh](install.sh) | Install Docker, generate local secrets and start the server |
| [nginx-ip.sh](nginx-ip.sh) | Set up HTTPS and WebSocket proxying for a dedicated public IPv4 address |
| [docker-compose.yml](docker-compose.yml) | Run the container with local port binding and persistent data |
| [start-server.bat](start-server.bat) | Run the Windows server from its own folder |
| [start-server-mcp.bat](start-server-mcp.bat) | Run the Windows server with MCP enabled |
| [start-server.sh](start-server.sh) | Run the Linux server from its own directory |
| [.env.example](.env.example) | See startup settings, defaults and optional parameters |

## Issues

[Browse issues](https://github.com/requorum/reside/issues) · [Report a bug](https://github.com/requorum/reside/issues/new?template=bug_report.md)

Include the release version, your platform, steps to reproduce and a short log with tokens and account details removed.
