CHAOTIC IDLE - PRIMEIRA ENTREGA DE INTERFACE

O que foi adicionado:
- login.tscn / login.gd: tela inicial para digitar o nome do jogador.
- main_menu.tscn / main_menu.gd: menu com três opções inspirado na imagem de referência.
- pvp_placeholder.tscn / pvp_placeholder.gd: tela temporária ao clicar em MODO BATALHA 1 V 1.
- player_session.gd: guarda o nome durante a execução do jogo.

Integração:
- project.godot foi alterado para iniciar em res://login.tscn.
- PlayerSession foi registrado como Autoload.
- main.tscn, battlefield.gd, creature.gd e os protótipos anteriores foram preservados.

Como testar:
1. Faça backup do projeto atual.
2. Extraia este ZIP.
3. Abra a pasta chaotic-idle no Godot 4.7.
4. Execute o projeto (F6/F5 ou botão Play).
5. Digite um nome com pelo menos 2 caracteres.
6. O menu principal será aberto.
7. Clique em MODO BATALHA 1 V 1 para ver a tela provisória.

Observações:
- O campo de nome é apenas identificação local temporária, NÃO é login/autenticação online.
- As opções TESTE DE VOO e TESTE DE PERSONAGEM SOLO ficam desativadas nesta primeira entrega.
- O botão PvP abre uma tela provisória; seleção de criaturas, matchmaking e rede serão implementados depois.
- O visual é montado por GDScript usando controles nativos da Godot. Não depende de fontes ou imagens externas.
