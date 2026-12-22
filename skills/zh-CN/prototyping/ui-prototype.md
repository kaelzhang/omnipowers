# UI 原型

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 变体矩阵

变体矩阵 — 同一路由上结构截然不同的多套 UI 变体（在布局、信息层级与核心操作入口上彼此区分，而非仅换配色、改文案或调间距），能在宿主界面内实时切换。

- 构建变体矩阵时 → 你 SHOULD 构建 3 个变体，仅在设计问题本身具有更少或更多截然不同的结构方向时在 2 到 5 个之间调整。
- 构建变体矩阵时 → 你 MUST NOT 超过 5 个变体、让各变体共用同一套布局外壳、触发真实写操作，或引入新的包管理器、运行时或样式库。
- 编写每个变体时 → 变体 MUST 使用宿主项目现有的组件库与样式系统、导出命名清晰的组件（`VariantA`、`VariantB`、…），并在两份草稿结构趋同时按明确结构约束重做一份。
- 变体用到宿主页面已有的小型叶子控件时 → 变体 MAY 复用这些既有小型叶子组件。

## 嵌入真实页面、切换器与生产闸门

- 嵌入变体时 → 你 MUST 默认将变体嵌入现有真实页面，保留真实页头、侧栏、数据形态与信息密度。
- 不存在合适的宿主页面时 → 你 MAY 仅在此条件下按项目既有路由约定创建路径含 `prototype` 的独立路由，并在设计问题旁写明无合适宿主页面的原因。
- 宿主 UI 框架没有现成的变体或预览切换机制时 → 除非宿主的路由或布局要求采用别的无侵入切换控件，否则你 SHOULD 默认通过框架路由的 `?variant=` 查询参数配合视口底部中央的高对比度悬浮胶囊切换器切换变体：

```
variant = searchParams.get("variant") ?? "A"
renderVariant(variant, data)   // VariantA | VariantB | VariantC
renderPrototypeSwitcher(["A", "B", "C"], variant)
```

- 切换器支持键盘快捷键切换变体时 → 在 input、textarea 或 contenteditable 元素获得焦点期间，切换器 MUST NOT 拦截按键。
- 保护生产构建与交接时 → 原型变体和切换器 MUST 通过宿主构建时的非生产环境检查对生产构建彻底屏蔽，且原型代码 MUST NOT 原样转正为生产代码。
