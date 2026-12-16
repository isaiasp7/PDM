# ChessLab

> Aplicativo Flutter de análise e estudo de xadrez focado em aprendizado de aberturas e feedback sobre os próprios erros.

## Sobre o projeto

O **ChessLab** é um aplicativo mobile desenvolvido em Flutter (Android) para jogadores que desejam evoluir no xadrez a partir das suas próprias partidas jogadas no **chess.com**.

Em vez de competir com plataformas de jogo online, o ChessLab funciona como um **caderno inteligente de revisão e estudo**:
1. Você exporta suas partidas em formato **PGN** do chess.com e importa no app (arquivo `.pgn` ou texto colado).
2. Revisa cada lance em um tabuleiro interativo na paleta **Bege Clássico**, com peças clássicas de alto contraste.
3. Utiliza **créditos** para liberar análises lance a lance com classificação de jogadas, gráfico de avaliação e precisão.
4. Ganha novos créditos cumprindo **desafios mensais de estudo**, que incentivam a prática de aberturas específicas — e cada desafio inclui uma ilustração interativa da posição explicando **por que** e **quando** usá-la.

---

## Funcionalidades

| ID | Funcionalidade | Descrição |
|---|---|---|
| RF-01 | Importar partidas | Leitura de arquivo `.pgn` ou texto colado, com suporte a múltiplas partidas e detecção de duplicadas por hash |
| RF-02 | Revisão no tabuleiro | Navegação lance a lance (início, anterior, próximo, fim), inversão de tabuleiro e faixa deslizante de lances |
| RF-03 | Análise com engine | Avaliação local posição a posição (e suporte a avaliação em nuvem), consumindo 1 crédito por partida nova |
| RF-04 | Classificação de lances | Classificação em: *Brilhante, Melhor, Ótimo, Bom, Livro, Imprecisão, Erro e Capivarada* |
| RF-05 | Resumo da partida | Gráfico de avaliação, precisão (%) do jogador e do adversário, e contagem por tipo de lance |
| RF-06 | Detecção de abertura | Identificação automática de abertura e código ECO, com estatísticas de aproveitamento por abertura |
| RF-07 | Sistema de créditos | Saldo inicial de boas-vindas, extrato detalhado (`credit_ledger`) e bloqueio quando o saldo chega a zero |
| RF-08 | Desafios mensais | 5 desafios por mês (Fácil, Médio e Difícil), atualização automática ao importar partidas e tela de estudo da posição |
| RF-09 | Histórico local | Lista de partidas importadas com filtros (todas, analisadas, não analisadas) salva localmente |

---

## Como funciona o sistema de créditos e desafios

- **Importar e revisar** partidas já importadas é **sempre grátis**.
- **Analisar** uma partida pela primeira vez custa **1 crédito** (reabrir uma análise salva é grátis).
- Todo usuário começa com **3 créditos de boas-vindas**.
- Todos os meses são gerados **5 desafios** (2 fáceis = 1 crédito cada, 1 médio = 2 créditos, 2 difíceis = 3 créditos cada), totalizando **10 créditos por mês**.
- Os créditos não expiram e ficam registrados no **Extrato de créditos**.
- Ao tocar em qualquer desafio na aba **Desafios**, você visualiza a posição no tabuleiro e entende a importância estratégica e o momento ideal para jogá-la.

---

## Como exportar um PGN no chess.com e importar no ChessLab

1. Acesse sua partida ou histórico de partidas no **chess.com**.
2. Clique em **Compartilhar / Baixar PGN** e copie o texto ou baixe o arquivo `.pgn`.
3. No **ChessLab**, abra a aba **Partidas** e toque em **+ Importar**.
4. Escolha o arquivo `.pgn` ou cole o texto diretamente.
5. Suas partidas serão adicionadas automaticamente e os desafios compatíveis avançarão na hora.

---

## Tecnologias utilizadas

- **Flutter 3.x / Dart 3.x**
- **dartchess** — leitura de PGN, validação de regras e geração de FEN
- **flutter_svg** — renderização vetorial das peças clássicas
- **sqflite** — banco de dados local SQLite
- **shared_preferences** — preferências do usuário
- **file_picker** — seleção de arquivos `.pgn`
- **fl_chart** — gráfico de avaliação da partida
- **flutter_test** — testes unitários da classificação, importação PGN e desafios

---

## Download (APK Android)

- Instalável direto no repositório: [`release/app-release.apk`](release/app-release.apk)

---

## Como rodar o projeto

```bash
# Instalar dependências
flutter pub get

# Rodar testes unitários
flutter test

# Executar no dispositivo ou emulador conectado
flutter run

# Gerar APK de release
flutter build apk --release
```

---

## Limitações conhecidas

- A classificação **Brilhante** utiliza uma heurística simplificada de sacrifício vantajoso/equilibrado.
- O aplicativo funciona de forma totalmente offline com armazenamento local (sem login ou sincronização em nuvem).
