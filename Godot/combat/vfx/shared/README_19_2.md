# Task 19.2 — Fundação técnica opt-in
API nova: combat/vfx/shared/premium_attack_api.gd.
Não substitui nem modifica scripts existentes. Inferno Gust V19 permanece intacto.
Para novos ataques: preload da API; frame_at + draw_atlas para animação; shadow antes do sprite (restaura transformação identidade); burst para partículas; light para iluminação temporária; finish somente no evento real de término, uma vez por evento. Coordenadas locais ao pai. Configuração por ataque: element, particles, height.
Reutiliza quality.gd, vfx_manager.gd, perspective.gd e premium_depth.gd. Não cria novo sistema de colisões. Dissipação e fumaça usam os efeitos existentes; arte específica ainda deve ser criada.
Teste opcional na pasta Godot: godot --headless --path . --script res://combat/vfx/shared/tests/premium_attack_api_test.gd
Teste manual: abrir treino, lançar Inferno Gust em várias direções, comparar com V19; testar PvP, impacto e FPS em Web/mobile. Nenhum teste Godot executado nesta entrega.
