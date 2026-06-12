<h1 align="center">CalcEspaço</h1>
<p align="center">
  <img src="https://img.shields.io/badge/AutoLISP-990000?logo=commonlisp&logoColor=white&style=for-the-badge" />
  <img src="https://img.shields.io/badge/Windows%2011-%230079d5.svg?style=for-the-badge&logo=Windows%2011&logoColor=white" />
  <img src="https://img.shields.io/badge/AutoCAD-FF1111?logo=autocad&logoColor=white&style=for-the-badge" />
  <img src="https://img.shields.io/badge/status-active-success?style=for-the-badge" />
  <img src="https://img.shields.io/badge/license-MIT-green?style=for-the-badge" />
</p>

<p align="center">Este módulo permite medir espaços interiores no AutoCAD: desenha-se o pavimento clicando os vértices e o programa calcula automaticamente a área de pavimento/tecto, o perímetro e a área das paredes (com dedução de vãos de portas e janelas), gera uma etiqueta de resumo no desenho e exporta os resultados para CSV para orçamentação e controlo de obra.</p>

<p align="center">
  <img src="screenshot.png" />
</p>

---

## 🚀 Funcionalidades

- Desenho do pavimento por clique nos vértices (polilinha fechada criada automaticamente).
- Cálculo automático de:
  * Área de pavimento e de tecto (m²)
  * Perímetro do pavimento (ml)
  * Perímetro excluindo portas (ml)
  * Área total das paredes (m²) — perímetro × altura
  * Área das paredes excluindo vãos (m²)
  * Área de portas e janelas (m²)
- Valores por defeito inteligentes: paredes **2,7 m**, portas **2,1 m**, janelas **1,2 m**.
- Etiqueta **MText** no desenho com o resumo completo das medições.
- Exportação para **CSV** em modo *append* — vários espaços acumulam no mesmo ficheiro, com cabeçalho automático e escapamento de aspas/ponto-e-vírgula.
- Separador decimal configurável (`,` por defeito, compatível com Excel PT-PT).
- Handler de erros local — ESC a meio do comando não deixa o AutoCAD em estado inconsistente.
- Marca de **undo** por execução — um único CTRL+Z reverte a polilinha e a etiqueta.
- Avisos quando os vãos excedem a área das paredes ou o comprimento das portas excede o perímetro.

---

## 🛠️ Instalação

1. Copiar o ficheiro para a pasta de suporte do AutoCAD (Support Path):

   - `calcespaco.lsp`

2. No AutoCAD, carregar o LISP usando o comando:

   ```
   APPLOAD
   ```

   - Selecionar `calcespaco.lsp`.

3. Ao carregar, deverá aparecer a mensagem:

   - Módulo calcespaco.lsp v1.1 carregado com sucesso. Use `CALCESPACO` para executar os comandos.

---

## 📋 Fluxo de Uso

1. Executar o comando no AutoCAD:

   ```
   CALCESPACO
   ```

2. Digitar o **nome do espaço** (ex: Sala, Quarto 1). Enter vazio assume "Espaço".

3. **Desenhar o pavimento** clicando os vértices; Enter para fechar (mínimo 3 pontos).

4. Indicar a **altura das paredes** (Enter assume 2,7 m).

5. Marcar as **portas** clicando ponto inicial e final de cada uma, indicando a altura (Enter assume 2,1 m). Enter sem clicar termina.

6. Marcar as **janelas** da mesma forma (Enter assume 1,2 m de altura).

7. Clicar o **ponto de inserção da etiqueta** de resumo.

8. Escolher onde **guardar o CSV** (ou cancelar para não exportar). Se escolher um CSV já existente, os novos dados são acrescentados no fim.

---

## 📁 Estrutura do Código

- `calcespaco.lsp` → Código principal do módulo.
- `resultado.csv` → Ficheiro gerado com os resultados das medições (nome à escolha do utilizador).

---

## ⚙️ Configuração

- **Separador decimal**: definido pela variável `*CALCESPACO-DECIMAL*` no topo do `.lsp`.
  * `","` (por defeito) → compatível com Excel em Português de Portugal.
  * `"."` → formato internacional.

---

## ℹ️ Observações

- A área de tecto é assumida igual à área de pavimento.
- A área das paredes é calculada como perímetro × altura (paredes verticais de altura constante).
- A polilinha do pavimento e a etiqueta são criadas na layer corrente; a etiqueta é desenhada a vermelho.
- Se o CSV estiver aberto noutro programa (ex: Excel), a exportação falha de forma controlada com aviso.
- Alturas de paredes, portas e janelas não aceitam valores nulos ou negativos.
- Todos os comentários e mensagens estão em **Português de Portugal**.

---

## 🔧 Requisitos

- AutoCAD versão **2010 ou superior** com suporte a AutoLISP e ActiveX (VLAX).
- Sistema operativo **Windows**.
- Permissões para criar e gravar ficheiros CSV.

---

## 🧪 Testado em

- AutoCAD 2020 e superiores.
- Ambiente Windows 10 / 11.

---

## 📝 Changelog

### v1.1 (2026-06)

- Corrigido: a quebra de linha da etiqueta MText só era convertida na primeira linha (`vl-string-subst` substitui apenas a primeira ocorrência); o texto passa a ser construído diretamente com `\P`.
- Corrigido: erro de digitação "Área dasportas" no resumo da linha de comandos.
- Corrigido: mensagem de carregamento referia "calespaco.lsp" em vez de "calcespaco.lsp".
- Corrigido: o nome do espaço com `;` ou aspas quebrava as colunas do CSV; passa a ser escapado.
- Melhorado: handler de erros local — ESC a meio do comando fecha o CSV e a marca de undo de forma limpa, sem mensagens de "quit / exit abort".
- Melhorado: marcas de undo (`StartUndoMark`/`EndUndoMark`) — um único CTRL+Z reverte toda a operação.
- Melhorado: removidos `(exit)` abruptos; fluxo estruturado com validações.
- Melhorado: variáveis locais devidamente declaradas (`p`, `fmt`) e removidas variáveis globais desnecessárias (`*acadApp*`, `*doc*`, `*ms*`).
- Melhorado: `initget 6` nas alturas — impede valores nulos ou negativos.
- Melhorado: separador decimal configurável (`,` por defeito para Excel PT-PT), consistente com o módulo `medidor_orcamentista`.
- Melhorado: avisos quando os vãos excedem a área das paredes ou o comprimento das portas excede o perímetro.
- Melhorado: vértices da polilinha gravados como pontos 2D (formato correto para LWPOLYLINE).
- Melhorado: valores por defeito visíveis nos prompts (ex: `<2.7>`).

### v1.0 (2025-09)

- Versão inicial.

---

## 🤝 Contribuição

Contribuições são bem-vindas — abre um *issue* ou um *pull request*.

---

### 📜 Licença

Distribuído sob a licença **MIT**. Ver o ficheiro [`LICENSE`](LICENSE) para os detalhes.
