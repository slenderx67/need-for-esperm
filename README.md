# NEED FOR SPERM — Versão 0.2 (Godot 4.8)

Jogo de corrida arcade 2.5D cartunesco com humor, inspirado na diversão de *Mario Kart* e na sensação de velocidade de *Need for Speed* — câmera isométrica ortogonal ampla, paleta biológica suave, 4 corredores oficiais, itens com texturas próprias e chegada cinematográfica no **Útero**.

## Novidades da Versão 0.2
- **Câmera Isométrica Ortogonal Ampla** (`IsometricCamera3D.gd`): projeção `PROJECTION_ORTHOGONAL`, inclinação aproximada de `40°`, afastada com boa leitura de curvas, obstáculos e corredores lado a lado, além de zoom suave em curvas e turbo.
- **Paleta Orgânica Equilibrada** (`Main.tscn` + shaders): rosa antigo, rosa coral, vinho suave, bege rosado, lilás discreto e dourado moderado — sem brilho estourado nem neon excessivo.
- **Novas Texturas 512×512 Contínuas** (`assets/textures/`): chão úmido orgânico, paredes com dobras biológicas, cúpula aveludada do Útero, obstáculos manchados, glóbulos brancos, setas de turbo animadas e embalagens dos 4 itens.
- **Pista Muito Mais Larga & ~5 Minutos de Corrida** (`TrackData2D.gd`):
  - Largura ampliada (`720 px` a `1.080 px`).
  - Percurso contínuo sinuoso de **~121.390 px** (~5 min em corrida normal), sem dobras de parede ou sobreposição.
  - 7 zonas: *Largada*, *Canal Rápido*, *Curvas Rosadas*, *Canal Vaginal* (com atalho!), *Zona dos Glóbulos*, *Túnel Turbo* (arcos abertos no topo!) e *Útero*.
- **Os Quatro Corredores Oficiais** (`RaceManager.gd` + `SpermVisual3D.gd`):
  1. **Carlos** (jogador) — branco perolado suave, olhos azul-claros, sorriso confiante.
  2. **Gui** — **PRETO GRAFITE** com acabamento suave, olhos verdes claros, sorriso provocador.
  3. **Juão** — rosa coral, olhos castanhos, expressão engraçada.
  4. **Vitu** — amarelo-dourado, olhos verdes claros, sorriso malicioso.
  - Olhos com contorno escuro, íris/pupila/brilho elevados para leitura isométrica, bocas expressivas, cauda animada acompanhando a velocidade e animações de vitória/derrota.
- **Itens Texturizados + Ícones PNG na Hotbar**:
  - **Camisinha NEON** — embalagem verde com texto `NEON` legível e escudo verde translúcido.
  - **Espermicida** — embalagem branca e azulada com nuvem borbulhante.
  - **Pílula do Dia Seguinte** — embalagem rosa e branca com onda expansiva.
  - **DIU (Raro)** — modelo metálico em T com bobinas de cobre.
- **Glóbulos Brancos (`WhiteBloodCell2D.gd`)**: criaturas cartunescas com olhos, sobrancelhas e perseguição leve dentro da pista.
- **Contagem Regressiva Oficial**: `3 → 2 → 1 →` **`EJACULAÇÃO INICIADA!`** com banner animado e SFX (`countdown_beep.wav` / `countdown_go.wav`).
- **Correntes de Fluido & Bolhas Coloridas**: áreas de correnteza suave e bolhas translúcidas de vários tamanhos/cores com partículas ao estourar.

## Controles
- **W / ↑**: Acelerar
- **S / ↓**: Frear / Ré
- **A / D ou ← / →**: Virar
- **Shift**: Drift (recarrega **TSÃO** mais rápido)
- **Espaço**: Turbo (**TSÃO**)
- **1 / 2 / 3**: Selecionar slot da hotbar
- **E / F / Enter**: Usar item
- **F2**: Debug da blocagem 2D
- **R**: Reiniciar corrida

## Como executar
1. Abra o **Godot 4.8** → **Import** → `project.godot` (o Godot importará automaticamente as novas texturas `.png` e áudios `.wav`).
2. Pressione **F5** para jogar.

*(Backup da versão original preservado fora da pasta do projeto em `backup_v1_original/` e no `.zip` enviado.)*
