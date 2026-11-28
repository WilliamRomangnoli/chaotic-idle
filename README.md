# Chaotic Idle — MVP

Cliente Godot 4 e servidor Python. Abra `Godot/project.godot` no editor. O servidor permanece em `Servidor/`; consulte os requisitos e instruções originais em `docs/archive/`.

## Organização
- `Godot/core`: sessão e navegação.
- `Godot/ui`: menus, HUD, ícones e controles.
- `Godot/creatures`: sprites e lógica de criaturas. O script histórico `siado.gd` representa Maxxor.
- `Godot/combat`: habilidades e efeitos por criatura.
- `Godot/modes`: PvP e treinamento.
- `Godot/network`: configuração de conexão.
- `Godot/world`: arena.
- `Godot/legacy`: versões antigas da HUD e recursos preservados para evitar quebra de classes globais.
- `Servidor`: servidor e testes.

## Colaboração
Crie branches `feature/nome` ou `fix/nome`, abra pull requests para `main`, evite commits de cache e exportações. Preserve arquivos `.uid` e `.import`. Teste login, seleção, treino e PvP com ambas as criaturas antes de mesclar. Mudanças no protocolo ou regras de combate exigem coordenação entre cliente e servidor.

## Migração
A reorganização não modifica intencionalmente regras de jogo. Referências `res://` foram atualizadas. O editor deve reimportar os recursos na primeira abertura. Teste no Godot antes de publicar.
