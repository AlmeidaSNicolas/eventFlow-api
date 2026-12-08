<div align="center">

# PortfolioSync API

**Spring Boot API that keeps my portfolio's projects in sync with GitHub, through webhooks.**

[![CI](https://github.com/AlmeidaSNicolas/portfoliosync-api/actions/workflows/ci.yml/badge.svg)](https://github.com/AlmeidaSNicolas/portfoliosync-api/actions/workflows/ci.yml)
![Java](https://img.shields.io/badge/Java-21-ED8B00?logo=openjdk&logoColor=white)
![Spring Boot](https://img.shields.io/badge/Spring%20Boot-4.1-6DB33F?logo=springboot&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-17-4169E1?logo=postgresql&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![Deploy](https://img.shields.io/badge/Deploy-Render%20%2B%20Neon-46E3B7)

</div>

---

## At a glance

| | |
| --- | --- |
| **What it does** | Publishes a repository on my portfolio when I push it with the `portfolio` topic and a `portfolio.json` file. |
| **How** | GitHub sends a signed webhook, the API validates it (HMAC-SHA256), reads the repository and stores the project. |
| **Where it runs** | Render (Docker web service) with Neon PostgreSQL 17, both in Frankfurt. |
| **Status** | Sprints 0 to 6 done. The portfolio site reads `GET /api/projects` with ISR and a static fallback. |
| **Key numbers** | 3 endpoints (1 public read, 1 signed webhook, 1 admin resync) · 2 languages (ES/EN) · 2 tables · 1 CI pipeline with Testcontainers |

## Contents

- [How it works](#how-it-works)
- [Repository convention](#repository-convention)
- [Data model](#data-model)
- [API](#api)
- [Security](#security)
- [Tech stack](#tech-stack)
- [Running locally](#running-locally)
- [Roadmap](#roadmap)

---

<!--
  Everything from "## How it works" down stays exactly as in the current README.md.
  Only the header above is new. The Mermaid diagrams there are rendered by GitHub
  as diagrams, so they already work as visuals.
-->
