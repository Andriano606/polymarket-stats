# CLAUDE.md - Polymarket Agent Instructions

This repository contains tools and documentation for building on Polymarket.

## Core Instructions

- **Progressive Disclosure**: When handling Polymarket tasks, first load `.claude/skills/web3-polymarket/SKILL.md`. It contains the most common patterns, API endpoints, and contract addresses.
- **Reference Documentation**: Load specific documentation in `.claude/skills/web3-polymarket/` on-demand for deeper tasks:
    - Trading patterns: `order-patterns.md`
    - Market/Orderbook data: `market-data.md`
    - Authentication/Keys: `authentication.md`
    - Real-time streams: `websocket.md`
    - Asset bridging: `bridge.md`
    - Relayer/Gasless: `gasless.md`
    - Conditional tokens: `ctf-operations.md`

## Polymarket Environment
- **Network**: Polygon (Chain ID: 137)
- **Primary Token**: USDC.e (0x2791Bca1f2de4661ED88A30C99A7a9449Aa84174)
- **CLOB Endpoint**: `https://clob.polymarket.com`

---
*Created and maintained according to Polymarket Agent Skills standard.*
