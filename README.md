# Espermagedom Race — Projeto Godot 4.8 (2.5D Isométrico)

Jogo de corrida arcade estilo Mario Kart inspirado em *Espermagedom*, começando nos **Testículos**, saindo pelo **Canal**, acelerando pelo **Canal Vaginal** até a linha de chegada no **Útero (Óvulo)**.

A física e a blocagem da pista são **100% em 2D** (`CharacterBody2D`, `StaticBody2D`, `Area2D`, `CollisionPolygon2D`), espelhadas em tempo real em uma câmera **isométrica 2.5D** com renderização **Forward+ ultra-realista** da Godot 4.8.

## Como abrir quando instalar o Godot
1. Baixe o **Godot 4.8** (ou 4.x com Forward+).
2. Abra o Project Manager → **Import** → selecione `project.godot` dentro desta pasta (`Downloads/espermagedom_race`).
3. Pressione **F5** para jogar!

## Controles
- **W / ↑**: Acelerar
- **S / ↓**: Frear / Ré
- **A / D ou ← / →**: Virar (a cabeça inclina e a cauda chicoteia conforme velocidade e curva)
- **Shift**: Drift (faz curvas mais fechadas e recarrega a barra **Tsão** muito mais rápido)
- **Espaço**: Turbo usando a barra de estamina **Tsão** (vermelha)
- **1 / 2 / 3**: Selecionar slot da hotbar de itens
- **E / F / Enter**: Usar item contraceptivo selecionado
- **F2**: Mostrar/ocultar sobreposição de debug da blocagem 2D
- **R**: Reiniciar corrida

## Itens contraceptivos (Hotbar de 3 slots)
- **Pílula**: Turbo intenso temporário + aura de empurrão lateral
- **DIU**: Armadilha em formato de "T" solta na pista (causa spin-out e perda de velocidade em quem encostar)
- **Camisinha**: Bolha elástica protetora que absorve 1 impacto e rebate rivais com força

> Para adicionar novos itens no futuro: registre o novo item em `scripts/items/ItemDefinition.gd` e `scripts/items/ItemCatalog.gd`, adicione o ícone sólido roxo em `scripts/ui/ProceduralHUD.gd` (`_draw_item_icon_filled`) e o efeito em `scripts/physics/Racer2D.gd` / `scripts/core/RaceManager.gd`.

## Renderização Ultra-Realista (Forward+)
Configurado em `project.godot` e `scenes/Main.tscn`:
- **Forward+ Renderer**, **MSAA 4x**, **TAA**, **FXAA**, **Anisotropia 16x**
- **Sombras Direcionais 4096×4096** (filtro Ultra)
- **Tonemapping ACES**, **SSR**, **SSAO High**, **SSIL High**, **SDFGI**, **HDR Glow/Bloom**, **Volumetric Fog**
- Shaders customizados em `shaders/` com subsurface translucency, clearcoat molhado e reflexos orgânicos.

## Interface Procedural Minimalista
- Fonte branca do Google Fonts: **Chakra Petch** (`assets/fonts/`)
- Painéis escuros **inclinados/isométricos** desenhados proceduralmente em `scripts/ui/ProceduralHUD.gd`
- **Sem outlines** — estética flat minimalista em **roxo e rosa**
- Velocímetro no canto inferior esquerdo + barra de estamina **`Tsão`** em **vermelho**
- Hotbar com **3 slots roxos semi-transparentes** e **ícones roxos preenchidos sem linhas finas**
