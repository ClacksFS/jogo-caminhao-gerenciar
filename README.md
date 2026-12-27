# Jogo de Gerenciamento de Caminhão (Godot 4.8)

Protótipo de jogo de gerenciamento e logística rodoviária na Europa desenvolvido em **Godot 4.8** com **GDScript**.

## O que já está implementado
- **Mapa da Europa em 3D (`mundo_mapa.tscn` / `mundo_mapa.gd`)**: 11 países (Alemanha, Bélgica, Espanha, França, Itália, Luxemburgo, Países Baixos, Polônia, Portugal, Reino Unido e Suíça) sobre oceano com troca automática de nível de detalhe dos contornos conforme o zoom (`contornos_50.gd` e `contornos_10.gd`).
- **Câmera livre**: zoom focado no cursor, movimento por arrasto ou setas, rotação e inclinação (até 65°) com botão do meio/direito, tecla `T` (alterna 45°) e `Home` (vista superior).
- **Seleção e bandeiras (`bandeiras_paises.gd`)**: clique para destacar um país, bandeiras posicionadas (com linha-guia para Luxemburgo) e painel de informações ao passar o mouse.
- **Cidades (`dados_cidades.gd` / `rotulos_terreno.gd`)**: cidades baseadas em dados do Natural Earth exibidas em 3 níveis de zoom, evitando sobreposição de rótulos.

## Como executar
1. Abra o **Godot 4.8**.
2. Importe o arquivo `project.godot` desta pasta.
3. Pressione **F5** para rodar a cena principal (`mundo_mapa.tscn`).
