# Labirinto do Bárbaro

Jogo de sobrevivência num labirinto, feito em Godot 4.7. Você acorda no corpo de outra pessoa dentro de um mundo de fantasia medieval e precisa esconder que é um "espírito maligno" enquanto desce o Labirinto. Morte permanente.

**Jogar (computador ou celular):** https://anjus-crypto.github.io/labirinto-do-barbaro/

- Como jogar: [COMO_JOGAR.md](COMO_JOGAR.md)
- Instalar no celular: [PUBLICAR_NO_CELULAR.md](PUBLICAR_NO_CELULAR.md)

## Créditos e licença

Criado por **anjus-crypto**.

Você pode usar, compartilhar e modificar este jogo, inclusive comercialmente, **desde que dê os créditos ao autor**: cite "Labirinto do Bárbaro, criado por anjus-crypto" e coloque o link para este repositório. Termos completos em [LICENSE](LICENSE) (CC BY 4.0).

## Para mexer no jogo

- `nucleo/` regras da luta, sem nada de tela · `dados/monstros.json` os monstros e essências (gerado por `art/gerar_catalogo.py`) · `scripts/` cidade, história, menus · `visao/` cena 3D e som
- `sh testes/rodar.sh` testa as regras · `sh testes/macacos.sh` joga partidas ao acaso procurando erros
