# OkHttp for OpenHarmony

A powerful and efficient HTTP client library for OpenHarmony ecosystem, ported from the popular OkHttp framework.

## 📖 Documentation

Please select your preferred language:

- **[中文文档 (Chinese)](README_zh.md)** - 完整的中文使用指南
- **[English Documentation](README_en.md)** - Complete English guide

## 📦 Quick Installation

```bash
ohpm install @harmony-lib/okhttp
```

## ⚡ Quick Start

```typescript
import { OkHttpClient, Request } from '@harmony-lib/okhttp';

const client = new OkHttpClient.Builder().build();
const request = new Request.Builder()
  .url('https://api.example.com/data')
  .build();

const response = await client.newCall(request).execute();
console.log(await response.body?.toString());
```

## 📜 License

Apache License 2.0

---

**For detailed documentation, examples, and advanced features, please refer to the language-specific documentation above.**
