<p align="center">
  <img src="docs/loja/banner-gta-vi-hud.svg" alt="GTA VI HUD — Mostrador animado para Garmin vívoactive 6" width="100%" />
</p>

<p align="center">
  <a href="#-vídeo-de-prévia"><strong>Vídeo (1080p)</strong></a> &nbsp;·&nbsp;
  <a href="#-galeria-da-loja"><strong>Galeria</strong></a> &nbsp;·&nbsp;
  <a href="#-animações-em-tempo-real"><strong>GIFs ao vivo</strong></a> &nbsp;·&nbsp;
  <a href="#-arquitetura-de-renderização"><strong>Arquitetura (7 camadas)</strong></a> &nbsp;·&nbsp;
  <a href="#-temas-e-modo-estresse"><strong>Temas & Estresse</strong></a> &nbsp;·&nbsp;
  <a href="#-configurações-no-connect-iq"><strong>Configurações</strong></a> &nbsp;·&nbsp;
  <a href="#-ambiente-build-e-pipeline"><strong>Build & Pipeline</strong></a>
</p>

> **GTA VI HUD** é um mostrador animado Connect IQ escrito em **Monkey C** para o **Garmin vívoactive 6** (`vivoactive6` · 390×390 AMOLED · SDK 9.3.0). Une animação contínua a **10 fps**, HUD inspirado em jogos de mundo aberto, **6 cenas sazonais automáticas** e **modo estresse reativo (≥ 75)** — estruturado em **7 camadas independentes** para manter o framerate liso com **0 repinturas de tela cheia por segundo**.

- **Por que 7 camadas**: o Connect IQ impõe limites rígidos de memória e bateria em animações a 10 fps; isolar micro-camadas evita repintar a tela AMOLED inteira a cada frame.
- **Status & Compatibilidade**: projeto pessoal ativo, exclusivo para **Garmin vívoactive 6 (`390×390`)** com SDK 9.3.0 (outros relógios exigem adaptar coordenadas e recursos).

---

## 🎬 Vídeo de prévia

<p align="center">
  <a href="docs/loja/gta-vi-hud-preview.mp4">
    <img src="docs/loja/video-preview-thumb.jpg" alt="Assistir vídeo de prévia do GTA VI HUD (1080p · 28s)" width="88%" />
  </a>
  <br/>
  <a href="docs/loja/gta-vi-hud-preview.mp4"><strong>▶ Assistir vídeo de prévia em Full HD (1080p · 30 fps · 28 s com trilha synthwave)</strong></a>
</p>

---

## 📸 Galeria da loja

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/loja/1-gta-vi-hud.jpg" alt="GTA VI HUD — tema diário" width="240" /><br/>
      <strong>GTA VI HUD</strong><br/>
      <sub>Tema diário · Pôr do sol & minimapa dia/noite</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/loja/2-modo-estresse.jpg" alt="Modo Estresse" width="240" /><br/>
      <strong>Modo Estresse (≥ 75)</strong><br/>
      <sub>5 estrelas vermelhas, item no mapa e sirene</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/loja/3-natal.jpg" alt="Especial Natal" width="240" /><br/>
      <strong>Especial Natal</strong><br/>
      <sub>24 e 25/12 · Neve, trenó e bolas natalinas</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="33%">
      <img src="docs/loja/4-reveillon.jpg" alt="Réveillon" width="240" /><br/>
      <strong>Réveillon</strong><br/>
      <sub>31/12 e 01/01 · Fogos e bolhas de champanhe</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/loja/5-aniversario.jpg" alt="Aniversário" width="240" /><br/>
      <strong>Aniversário</strong><br/>
      <sub>Cor pelo perfil Garmin + balões com a idade</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/loja/6-terror.jpg" alt="Modo Terror" width="240" /><br/>
      <strong>Modo Terror</strong><br/>
      <sub>Sexta-feira 13 e 31/10 · Caveiras, fantasma e sangue</sub>
    </td>
  </tr>
</table>

---

## 🎬 Animações em tempo real

<details>
<summary><strong>Abrir prévia animada (Normal × Modo Estresse em cada tema)</strong></summary>
<br/>

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/gifs/costa.gif" alt="Loop GTA VI HUD" width="220" /><br/>
      <strong>GTA VI HUD</strong>
    </td>
    <td align="center" width="33%">
      <img src="docs/gifs/terror.gif" alt="Loop Terror" width="220" /><br/>
      <strong>Modo Terror</strong>
    </td>
    <td align="center" width="33%">
      <img src="docs/gifs/natal.gif" alt="Loop Natal" width="220" /><br/>
      <strong>Especial Natal</strong>
    </td>
  </tr>
  <tr>
    <td align="center" width="33%">
      <img src="docs/gifs/reveillon.gif" alt="Loop Réveillon" width="220" /><br/>
      <strong>Réveillon</strong>
    </td>
    <td align="center" width="33%">
      <img src="docs/gifs/aniversario.gif" alt="Loop Aniversário Azul" width="220" /><br/>
      <strong>Aniversário (Azul)</strong>
    </td>
    <td align="center" width="33%">
      <img src="docs/gifs/aniversario-rosa.gif" alt="Loop Aniversário Rosa" width="220" /><br/>
      <strong>Aniversário (Rosa)</strong>
    </td>
  </tr>
</table>

</details>

---

## ⚙️ Arquitetura de renderização

<p align="center">
  <img src="docs/loja/arquitetura-camadas.svg" alt="Pipeline de composição em 7 camadas independentes" width="100%" />
</p>

### Decisões de engenharia, memória e bateria

| Mecanismo | Implementação (`source/CostaView.mc`) | Ganho técnico |
| --- | --- | --- |
| **Dirty-check do HUD (`hudKey`)** | O layer principal `_hud` (`390×390`) só redesenha quando a assinatura composta (`hora`, `data`, `temperatura`, `cena`, `layout`, `métricas`) muda. | **0 repinturas de tela cheia** nos tiques de 1 Hz. |
| **Micro-camadas isoladas** | `_sec` (`90×90`), `_hrL` (`90×34`), `_starL` (`134×36`) e `_ageL` (`92×96`) atualizam apenas sua bounding box. | `_sec` repinta apenas **5,3% da área** (`8.100 / 152.100 px`) por segundo. |
| **Throttling de sensores** | Passos, calorias, bateria, Body Battery e distância são reavaliados no máximo a cada 5 s (`_awakeTicks % 5 == 0`). | Reduz chamadas a `ActivityMonitor` e `SensorHistory`. |
| **Cache de rotação afim** | Faixa inclinada de `-3,4°` (`AffineTransform.rotate(-0.06)`) pré-renderizada em `Graphics.BufferedBitmap` com filtro bilinear. | Evita recálculo de matriz afim a cada frame. |
| **Lazy-loading por tema** | Dígitos sazonais (`_hal`, `_fxd`, `_fxc`), balões (`_ageBmp`), sirene (`_sirR`/`_sirB`) e minimapa (`_map`) só entram na RAM quando ativos. | Mantém o pico de memória folgado dentro do limite do relógio. |
| **Always-On Display (AOD)** | Hora em contorno com degradê vertical na paleta do tema, silhueta de skyline e deslocamento automático de pixels por minuto. | Proteção contra burn-in em painel AMOLED e baixo consumo. |
| **Permissões mínimas** | `manifest.xml` solicita apenas `SensorHistory` (Body Battery) e `UserProfile` (gênero/idade no aniversário), `minApiLevel="5.0.0"`. | Superfície mínima de permissões na Connect IQ Store. |

---

## 🎭 Temas e Modo Estresse

Quando o estresse medido atinge **≥ 75** (ou com a opção *Simular estresse alto* ativa), o HUD entra em **Modo Estresse**: as 5 estrelas piscam em vermelho, um elemento temático passa a rondar o minimapa (`_sec`) e um efeito discreto anima atrás do HUD (`_fxL`).

| ID | Tema | Ativação automática | Loop (`.mmm`) | Item no minimapa (`_sec`) | Efeito de fundo (`_fxL`) |
| :---: | --- | --- | --- | --- | --- |
| `0` | **GTA VI HUD** | Todos os dias | `costaloop` | Viatura piscando | Luz de sirene atrás do prédio |
| `1` | **Modo Terror** | Sexta-feira 13 e 31/10 | `f13loop` | Fantasma | Filetes de sangue na borda superior |
| `2` | **Especial Natal** | 24 e 25/12 | `natalloop` | Trenó com rena | Flocos de gelo nos cantos superiores |
| `3` | **Réveillon** | 31/12 e 01/01 | `revloop` | Taça de champanhe | Bolhas subindo atrás do HUD |
| `4` / `5` | **Aniversário** | Data configurada (`02/07`) | `nivmloop` / `nivfloop` | Caixa de presente | Cera de vela escorrendo no topo |

> **Destaques extras do HUD:** dois layouts selecionáveis (**Mapa + FUEL/NOS** ou **Mapa + barras curvas**), passos como saldo (`$`) no topo e *easter egg* às **`13:37`** com a hora em verde neon (`FONT_NUMBER_HOT`).

---

## 🎛️ Configurações no Connect IQ

<details>
<summary><strong>Ver propriedades configuráveis pelo app Connect IQ</strong></summary>
<br/>

| Propriedade | Tipo | Padrão | Descrição |
| --- | --- | :---: | --- |
| `SpecialDates` | `boolean` | `true` | Ativa/desativa temas de Natal, Réveillon e Aniversário |
| `BirthDay` | `number` | `2` | Dia do aniversário (1–31) |
| `BirthMonth` | `number` | `7` | Mês do aniversário (1–12) |
| `HudStyle` | `number` | `1` | `1` = Mapa + FUEL/NOS · `0` = Mapa + barras curvas |
| `PreviewScene` | `number` | `-1` | `-1` = automático · `0`–`5` = força um tema para prévia |
| `ForceStress` | `boolean` | `false` | Força estresse em 90 para testar o modo estresse |

</details>

---

## 🛠️ Ambiente, build e pipeline

<details>
<summary><strong>Estrutura do repositório, requisitos e comandos de build / export / monkeym</strong></summary>
<br/>

### Estrutura do repositório
| Caminho | Responsabilidade |
| --- | --- |
| `source/CostaView.mc` | Núcleo do mostrador (7 camadas, HUD, temas, estresse e AOD) |
| `source/PainelApp.mc` | `Application.AppBase` — instancia `CostaView` e propaga `onSettingsChanged()` |
| `resources/animations/` | Loops `.mmm` compilados via `monkeym` para `vivoactive6` |
| `resources/drawables/` | Dígitos bitmap por tema, minimapas (`map_0..6`), sirene e balões (`age_0..9`) |
| `resources/settings/` | `properties.xml` (padrões) e `settings.xml` (interface no celular) |
| `resources/strings/strings.xml` | Textos do app em português |
| `docs/loja/` | Banner, diagrama SVG de arquitetura, capa 500×500 e 6 cards da loja |
| `docs/gifs/` | GIFs animados (Normal × Estresse) de cada tema |

### Requisitos no Mac
- Connect IQ SDK 9.3.0 (`~/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg`)
- `ciqkit` em `~/.local/bin/ciqkit` e `simshot` em `~/.local/bin/simshot`
- Developer key em `~/.garmin/developer_key.der` (**nunca commitar**)

### Build, simulador e pacote da loja
```sh
# Build estrito (typecheck 3)
~/.local/bin/ciqkit build vivoactive6

# Abrir no simulador
~/.local/bin/ciqkit sim launch vivoactive6

# Gerar pacote .iq para envio na Connect IQ Store
~/.local/bin/ciqkit export dist/gta-vi-hud.iq
```

### Converter um GIF em animação `.mmm`
```sh
SDK=$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")
bash "$SDK/bin/monkeym" -v tools/anim/costa_loop.gif -d vivoactive6 -f 10 -c 5 -p 3 -e costaloop -o /tmp/mm_costa/costa_loop.mmm
cp -R /tmp/mm_costa/costa_loop.mmm/ resources/animations/
```

### Checklist antes de gerar versão
- `DEBUG_SCENE = -1` e `DEBUG_KEY = false` em `source/CostaView.mc`
- `PreviewScene = -1` e `ForceStress = false` em `resources/settings/properties.xml`
- Sideload direto no relógio: copie o `.prg` de `bin/` para `GARMIN/APPS` via OpenMTP

</details>
