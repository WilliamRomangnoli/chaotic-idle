# Chaotic Idle — MVP

Cliente Godot 4.7 e servidor Python. Abra `Godot/project.godot` em uma pasta nova. O servidor permanece em `Servidor/` para preservar o deploy existente.

## Estrutura
- `Godot/core`: sessão, biblioteca de decks e navegação.
- `Godot/ui`: menus, HUD, ícones e controles.
- `Godot/creatures`: criaturas e animações; `shared/combat_creature.gd` é a classe base, também utilizada para Maxxor.
- `Godot/combat/rules`: cálculo de dano e definições de habilidades.
- `Godot/combat/targeting`: indicadores de mira.
- `Godot/combat/shared`: efeitos de combate reutilizados.
- `Godot/combat/maxxor`, `frafdo`: implementações específicas ainda utilizadas.
- `Godot/modes`: PvP, treino de decks e treino solo.
- `Godot/network`: configuração de conexão.
- `Godot/world/locations`: mapa e recursos.
- `Servidor`: backend e testes.

## Migração e validação
Use uma pasta nova, não sobreponha o projeto antigo. O cache `.godot` será recriado pelo editor. Consulte `docs/refactor_manifest.json` para os caminhos removidos e renomeados. Os arquivos de recursos `.uid` foram movidos junto aos scripts. Recursos visuais de uso dinâmico foram preservados por precaução.

Não houve mudança intencional nas regras de combate nem no protocolo. O servidor de produção não foi alterado. Execute `python -m unittest discover -v` dentro de `Servidor/`. O teste de integração `python test_server.py` é separado e requer servidor ativo. Nesta revisão, 27 testes passaram e um foi pulado; o teste de integração não terminou em 20 segundos. Não foi possível executar o Godot no ambiente de revisão.

Antes de publicar, teste login, criação e seleção de decks, treino solo e de decks, as 19 habilidades, controles PC/mobile, mapa, PvP, revanche e desconexão. Preserve os IDs das cartas e os arquivos de licença.
