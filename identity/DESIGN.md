---
version: alpha
name: Scent Cue
description: Regras de design da app de coleção e descoberta de perfumes.
omitted:
  - spacing
colors:
  palette: Aço e ardósia
  light:
    canvas: "#F0F2F1"
    stage: "#E1E6E7"
    shelf: "#BBC9CB"
    accent: "#35545F"
    ink: "#1C2328"
    muted: "#4B626B"
    line: "#C7D0D2"
  dark:
    canvas: "#1C2328"
    stage: "#2C3A42"
    shelf: "#485A62"
    accent: "#A7BEC7"
    ink: "#F0F2F1"
    muted: "#AFBDC1"
    line: "#3F4E55"
  segments:
    nicho: { light: "#873A82", dark: "#E995E2", shape: losango }
    designer: { light: "#2C6E8F", dark: "#7CC3E0", shape: círculo }
    arabe: { light: "#A8561F", dark: "#E8A36B", shape: arco }
  families:
    citrico: { light: "#867D04", dark: "#EBE050", glyph: gomo }
    aromatico: { light: "#6E519D", dark: "#C3A5F9", glyph: ramo }
    floral: { light: "#BA367C", dark: "#FE80BC", glyph: flor }
    aquatico: { light: "#037687", dark: "#5AD0E7", glyph: ondas }
    chipre: { light: "#2F7434", dark: "#8BD28D", glyph: musgo }
    amadeirado: { light: "#6D4D37", dark: "#BD9981", glyph: árvore }
    ambar: { light: "#BB6802", dark: "#FFB06E", glyph: resina }
    gourmand: { light: "#901D27", dark: "#E26B6A", glyph: tablete }
  tiers:
    S: { fill: ink, text: canvas }
    A: { light: "#50565A", dark: "#AEB2B3", text: canvas }
    B: { light: "#BCBFC0", dark: "#444B4F", text: ink }
    C: { outline: muted, text: ink }
    D: { outline: muted, dashed: true, text: muted }
typography:
  title:
    fontFamily: Newsreader
    weight: 500
    opticalSize: adaptado ao tamanho de texto
  text:
    fontFamily: Manrope
rounded:
  card: 22px
  tile: 18px
  chip: 999px
---

# Scent Cue · guia de design

## Overview

Scent Cue é uma app para guardar, comparar e descobrir perfumes. A montra mostra o que a pessoa tem e o que quer experimentar. O símbolo aprovado é um frasco de perfume facetado, com uma curva de luz recortada no vidro.

A [galeria](index.html) permite alternar entre Dia e Noite. A cor segue [`SteelPalette`](../app/lib/src/steel_theme.dart) e está espelhada em [`palette.css`](assets/brand/acorde/palette.css). A tipografia vive em [`typography.css`](assets/brand/fonts/typography.css).

## Colors

**Aço e ardósia** separa o fundo, a superfície da montra e o plano da prateleira. O acento identifica ações, seleção e foco, e usa a cor de fundo para o texto dos botões preenchidos. Texto principal, texto secundário e separadores têm papéis próprios nos dois temas.

Segmentos e famílias olfativas têm cores próprias em `palette.css`, com um par Dia/Noite em `light-dark()`. Cada cor tem pelo menos 3:1 de contraste com o fundo e a superfície nos dois temas e aparece sempre com uma forma e um nome. O acento não classifica nada.

Os tiers usam uma escala de tinta em vez de cores: quanto mais cheio, mais alto. A letra tem pelo menos 4.5:1 sobre o seu fundo.

## Typography

**Newsreader Medium** (500) é a fonte do logótipo e dos títulos, com tamanho ótico ajustado à escala. **Manrope** mantém a interface legível, da navegação e filtros aos preços, volumes, notas e rótulos. Usar algarismos tabulares em valores comparáveis. [Estudo tipográfico](../.artifacts/preview-scent-cue-type/index.html)

## Brand

- Símbolo aprovado: **03B · Curva de vidro**, na versão a cores em Aço e ardósia. Manter a curva vazada e o contraste entre frente, tampa e bisel. [SVG Dia](assets/brand/scent-cue/curva-day.svg) · [SVG Noite](assets/brand/scent-cue/curva-night.svg)
- Logótipo: símbolo + «Scent Cue» em Newsreader Medium. Manter a maiúscula inicial das duas palavras, também em texto.
- Fundos para o logótipo: fundo Dia, fundo Noite e plano da prateleira do tema ativo.
- Descritor em inglês: «Your perfume collection».
- O [leque de três tiras](assets/brand/acorde/symbol.svg) fica como referência anterior. A alteração dos ícones da app é uma entrega separada.

## Motion

Na app, a **Prova em papel** só aparece enquanto a coleção está a ser lida. A gota toca na mouillette e a mancha revela as três camadas. Assim que os dados chegam, a montra substitui o papel. Este gesto de carregamento é independente do símbolo. [Estudos de carregamento](../.artifacts/preview-loading/index.html)

## Sistema

Os [componentes partilhados](COMPONENTS.md) traduzem estes tokens em controlos Flutter para Dia e Noite.

| Elemento | Regra |
| --- | --- |
| Segmento | Nicho = losango ameixa, Designer = círculo azul, Árabe = arco cobre. Cor + forma + nome. |
| Família | Cítrico = gomo, Aromático = ramo, Floral = flor, Aquático = ondas, Chipre = musgo, Amadeirado = árvore, Âmbar = resina, Gourmand = tablete. Glifo de 16 px na cor da família, sempre com o nome. |
| Tier | S, A, B, C, D em Manrope, com descrição. Escala de tinta: S cheio na cor do texto, A cheio em cinza médio, B cheio em cinza claro, C só contorno, D contorno tracejado. Sem acento. O badge sozinho leva nome acessível («Tier S, assinatura»). |
| Pirâmide | Três linhas: Saída, Coração, Fundo, com a ponta de tira da cor correspondente. |
| Acordes | Barras horizontais por família, com glifo e nome. A família principal lidera e as outras mostram a percentagem face a ela. |
| Preço | Total e por ml lado a lado, sempre com moeda. Alertas de preço com o limite visível. |
| Dupe | Percentagem de semelhança em destaque, nome do original e poupança. |

## Voice

Fala como um amigo que percebe de perfumes, ao balcão. Nomes de notas certos, sem adjetivos de anúncio. Estados com palavras: «Na coleção», «Na lista de desejos», «Testado», «Amostra», «Vendido».

## Do's and Don'ts

- Usa os tokens e as fontes locais. Confere contraste em Dia e Noite.
- Não uses dourado, preto brilhante nem fotos de frascos como fundo de texto.
- Não uses cor como único sinal de segmento, família, tier ou estado.
- Não uses o acento para classificar. Fica para ações, seleção e foco, também no tier S.
- Esconde dos leitores de ecrã as formas e os glifos que acompanham um nome. Dá nome acessível à forma que aparece sozinha.
