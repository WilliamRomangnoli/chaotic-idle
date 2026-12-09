# Biblioteca Premium VFX — 19.1
Base: Inferno Gust V19. Extração conservadora de sprite atlas 4x4 e fitas de vento. A referência continua controlando tempo, cores, luz, partículas e shader. Não altera combate.

API: preload res://combat/vfx/shared/premium_vfx.gd. Chamar sprite e wind_segment apenas dentro de _draw do Node2D. wind_segment recebe idade e perfil low_cost explícitos. projected_position usa a projeção existente. ground_sorted recebe dicionários com ground_y. envelope recebe tempos em segundos. Não usar a idade visual para determinar acertos.

Próxima etapa: migrar outros ataques individualmente; validar FPS, impacto confirmado pelo combate e multiplayer. Teste de regressão: comparar V19 antes/depois nas quatro direções, modo econômico ligado/desligado, dissipação e ausência de erros no console. Godot não executado nesta entrega.
