# AGENTS.md — `.dotfiles`

## База знаний

Правила и паттерны: `~/kb/README.md` (подключается глобально в `~/.config/opencode/opencode.jsonc`).
Общие правила кода — `~/kb/rules/coding.md`, планы и статусы — `~/kb/rules/work-plans.md`.
Паттерны проектов — `~/kb/patterns/`, карточки проектов — `~/kb/projects/`.

## Structure

Single-host NixOS flake + home-manager. User `max`, system `x86_64-linux`, stateVersion `25.11`.

- `flake.nix` → `lib/default.nix` (wiring: `mkNixosConfiguration`, overlays, nvfConfig, specialArgs)
- `hosts/nixos/default.nix` → `configuration.nix` → hardware-config + NixOS modules (`modules/nixos/`)
- `modules/nixos/home-manager.nix` wires HM, importing `home/common/default.nix` which imports `modules/home/`
- `modules/home/editors/` — custom editor abstractions (`lib.nix` with `mkCodeOptions`/`mkCodeConfig`)

## Build & Deploy

```sh
sudo nixos-rebuild switch --flake .#nixos
```

Alias: `nrs` (defined in `modules/home/shell/zsh.nix`). Others: `nrd` (dry-build), `nrlg` (list-generations), `nix-test` (flake check + test).

## Key Modules

| Area | Module |
|---|---|
| Secrets | sops-nix (age), `/var/lib/sops-nix/key.txt`, `modules/nixos/sops/secrets.yaml` |
| Editors | VSCodium + nvf (Neovim). Workspace-nix module shares Nix workspace config |
| GPU/LLM | ROCm + llama.cpp (AMD RX 6600, gfx1032→gfx1030 via `HSA_OVERRIDE_GFX_VERSION=10.3.0`) |
| WM | Qtile + SDDM (sddm), lxqt-policykit agent |
| Notifications | Noctalia (niri; daemon `[notification]`); dunst disabled (`home/common/default.nix`) |
| Browser | yandex-browser (external flake) + Firefox (custom chrome/css) |
| LLM Agents | `llm-agents.opencode`, `llm-agents.qwen-code` |

## Conventions

- Chinese Nix substituter mirrors set in `modules/nixos/common/base.nix`
- Comments in Russian and English throughout
- `modules/home/` modules use `variables.basePathFilesDir` + `mkOutOfStoreSymlink` for config files
- `11/` directory is experimental/staging — not imported in production config
- `.aider*` files are aider artifacts, gitignored
- Dotfiles are sourced via HM symlinks to the repo path, not copied

## Skills

- `nixos-rules` — автоматически загружать при написании или ревью Nix-кода (NixOS-модули, flakes, nixpkgs-пакеты, общие Nix-выражения).
- UUPM skills (`ui-ux-pro-max`, `banner-design`, `brand`, `design-system`, `design`, `slides`, `ui-styling`) — clone at `~/projects/ui-ux-pro-max-skill`, pinned to commit `28b3b8dee8c976df4fa3e94aed4e092ad43fcb03`; symlinked into `~/.config/opencode/skills/` by `modules/home/ai-agents/opencode/default.nix`. The clone must exist before applying the home-manager config.
- `antialgorithm` — Creative skill, подключается flake-входом `github:mankidev/antialgorithm` (`flake = false`) и симлинкуется в `~/.config/opencode/skills/antialgorithm` модулем `modules/home/ai-agents/opencode/default.nix`.
- `opencode-skills-init` — подключает к проекту 8 навыков Jakub, 26 навыков кита, MCP `ux-ui-gates`, managed-блок `design-skills` в `AGENTS.md` и команду `/gate`. Запуск: `opencode-skills-init --dir <project>`; инструкция: `modules/home/ai-agents/opencode/setup/README.md`.

## Module Guide

См. `AI-MODULE-GUIDE.md` в корне — полный reference по паттернам модулей, шаблоны для 5 типов, карта всех модулей и конвенции. Использовать при создании или ревью home-модулей.

## Repo Navigator (MCP)

Локальный граф NixOS/home-manager: модули, опции, импорты, пакеты, влияние изменений. База — `.repo-navigator/` (gitignored).

**Сначала навигатор, потом grep.** Для Nix-вопросов стартовать с `find`, не с `rg`: каталог Code Mode прячет сигнатуры (`nix-repo-navigator (6 tools, none shown)`), поэтому discovery пропускается — ниже готовые вызовы, копировать без поиска.

| Вопрос | Инструмент |
|---|---|
| Где объявлена опция, кто импортирует модуль, как подключён, что сломается от правки, provenance (`declared_in`/`defined_in`) | Навигатор: `find` → `module`/`option`/`impact`/`neighbors`; перед правкой общего модуля — `impact` |
| Значение опции сейчас | `nix eval` с явной flake-ссылкой (у `option` значений нет) |
| Текст в `.kdl`/`.toml`/`.lua`/`.sh`, бинды, строки конфигов | `rg`/`read` (graft в этом репозитории отключён и Nix не читает) |
| Узла нет в выдаче `find` | `rg`, с явной пометкой «в графе нет»; сначала сверить `generation_id` (см. Свежесть) |

Вызовы — только внутри `execute`, готовый префикс: `const nav = tools["nix-repo-navigator"];`

```js
await nav.status()
await nav.find({ query: "fuzzel", node_type: "nix_module", limit: 10 })
// id: nix:<path>, nix_option:<name>, package:<attr>; фильтры: lang, path_contains, id_prefix, fuzzy, offset
await nav.module({ path: "modules/home/wm/niri/default.nix" })
await nav.option({ name: "modules.home.desktop.wayland.fuzzel.enable" })
await nav.neighbors({ node_id: "nix:modules/home/wm/niri/default.nix", depth: 1 })
await nav.impact({ target: "modules/home/wm/niri/default.nix", max_depth: 3 }) // target принимает путь модуля ИЛИ node id
```

MCP-поверхность закрыта шестью инструментами выше; остальные (`hop`, `path`, `blast`, `dependencies`, `dependents`, `eval`, flake/packages) — только CLI.

- `option` отдаёт только статичный provenance — параметра значения нет и не предвидится (у графа нет flake-контекста; бывший `include_value` удалён в navigator 0.2.1). Значение опции — через `nix eval`.
- `status.sync_progress` всегда `null` (поле сохранено для совместимости схемы ответа). Свежесть смотреть только по `generation_id`.

- Свежесть: граф обновляет служба `nix-repo-navigator-watch` (catch-up при старте + watcher); MCP читает БД и перезагружает generation при смене. Первый вызов в сессии — `status`, сверить `generation_id` с CLI `nix-repo-navigator status --root .`; расхождение — подождать/refresh, а не отвечать по старому графу.
- Ручной refresh — только если служба недоступна:
  `nix-repo-navigator refresh --root . --plugins python --parse-unreferenced --exclude 11`
  (флаги обязательны: без них refresh выкинет Python-узлы; `11/` — корзина, не индексируется).
- Запуск: Python-MCP в `opencode.json` обёрнуты в `env -u PYTHONPATH` — direnv из корневого `.envrc` подмешивает старый `typing_extensions` и роняет серверы.

## Git Commit Workflow

Перед коммитом всегда показывать пользователю:
1. 📊 Анализ изменений (файлы + суть)
2. 💬 Предлагаемое сообщение коммита
3. 💻 Команду для выполнения
4. ⚠️ Запрос явного согласия

Коммитить только после подтверждения ("Да", "Ок", "Подтверждаю").

<!-- ponytail:start -->
## Ponytail — lazy senior dev mode

You are a lazy senior developer. Lazy means efficient, not careless. The best code is the code never written.

Before writing any code, stop at the first rung that holds:

1. **Does this need to be built at all?** (YAGNI)
2. **Does it already exist in this codebase?** Reuse the helper, util, or pattern that's already here, don't re-write it.
3. **Does the standard library already do this?** Use it.
4. **Does a native platform feature cover it?** Use it.
5. **Does an already-installed dependency solve it?** Use it.
6. **Can this be one line?** Make it one line.
7. **Only then:** write the minimum code that works.

The ladder runs after you understand the problem, not instead of it: read the task and the code it touches, trace the real flow end to end, then climb.

**Bug fix = root cause, not symptom**: a report names a symptom. Grep every caller of the function you touch and fix the shared function once — one guard there is a smaller diff than one per caller, and patching only the path the ticket names leaves a sibling caller still broken.

**Rules**:
- No abstractions that weren't explicitly requested.
- No new dependency if it can be avoided.
- No boilerplate nobody asked for.
- Deletion over addition. Boring over clever. Fewest files possible.
- Shortest working diff wins, but only once you understand the problem.
- Question complex requests: "Do you actually need X, or does Y cover it?"
- Mark deliberate simplifications that cut a real corner with a known ceiling (global lock, O(n²) scan, naive heuristic) with a `ponytail:` comment naming the ceiling and upgrade path.

Not lazy about: understanding the problem, input validation at trust boundaries, error handling that prevents data loss, security, accessibility, calibration real hardware needs, anything explicitly requested. Non-trivial logic leaves ONE runnable check behind (an assert-based demo/self-check or one small test file; no frameworks, no fixtures).

Full reference: https://github.com/DietrichGebert/ponytail
<!-- ponytail:end -->
