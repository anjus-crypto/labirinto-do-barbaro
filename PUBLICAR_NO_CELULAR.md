# Labirinto do Bárbaro no celular

O jogo vira um **app instalável** (PWA) publicado pelo **GitHub Pages**:

- **Atualizações vêm do GitHub.** A cada envio (push) para a branch `main`, o GitHub monta a versão web sozinho (`.github/workflows/publicar.yml`) e publica. Quando o app abre, ele vê que há versão nova e pergunta se quer atualizar.
- **Os dados ficam no aparelho.** Recorde, configurações e a chave da API (se você pedir para lembrar) ficam guardados dentro do app, no celular. Nada disso vai para o GitHub, e atualizar o jogo não apaga esses dados. O app também pede ao navegador para não apagar esses dados.
- Funciona em **Android e iPhone**, sem loja de aplicativos.

## Passo a passo (uma vez só)

1. Crie uma conta em github.com (se não tiver) e um repositório novo, por exemplo `labirinto-do-barbaro`.
2. Envie o conteúdo desta pasta (`labirinto-do-barbaro/`) para a branch `main` do repositório. A pasta `web/` não precisa ir: o GitHub gera ela sozinho.
3. No repositório: **Settings → Pages → Source: GitHub Actions**.
4. Veja a aba **Actions**: a primeira publicação leva alguns minutos (baixa o Godot uma vez e guarda em cache).
5. O endereço do jogo fica assim: `https://SEU-USUARIO.github.io/labirinto-do-barbaro/`.

## Instalar no celular

- **Android (Chrome):** abra o endereço, toque nos três pontinhos e escolha **Instalar app** (ou "Adicionar à tela inicial").
- **iPhone (Safari):** abra o endereço, toque em **Compartilhar** e escolha **Adicionar à Tela de Início**.

O ícone do bárbaro aparece com os outros apps. Ele abre em tela cheia, deitado.

## Mandar uma atualização

Mude o jogo, faça commit e envie (push) para `main`. Em poucos minutos a versão nova está no ar. Na próxima vez que o app abrir com internet, aparece **"Nova versão disponível"**; é só tocar em **Atualizar agora**. Sem internet, o app abre a última versão baixada.

## Observações

- Os dados ficam só naquele aparelho. Se desinstalar o app ou limpar os dados do navegador, eles se perdem.
- A conversa com IA Claude precisa de internet; a IA local funciona sem.
