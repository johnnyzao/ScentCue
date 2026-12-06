# Scent Cue · ideias base

Documento vivo com a visão do produto. As ideias de partida estão marcadas com ★; o resto são propostas para discutir.

## Visão

Uma app para quem gosta de perfumes guardar a coleção, planear compras com cabeça e descobrir alternativas. Junta três coisas que hoje andam espalhadas por fóruns, folhas de cálculo e notas no telemóvel: **o que tenho**, **o que quero** e **quanto vale a pena pagar**.

## Nome

O nome escolhido é **Scent Cue**. O descritor «Your perfume collection» esclarece a função da app. A disponibilidade de marca, domínio e lojas não foi validada.

## Pilares

### 1. Montra ★

- **Na coleção** ★: frascos que a pessoa tem, com tamanho, ml restantes, data e preço de compra, loja e lote.
- **Lista de desejos** ★: o que quer comprar, com prioridade e preço-alvo.
- **Testados** e **amostras/decants**: o que já cheirou, com veredicto rápido.
- **Vendidos ou trocados**: histórico, para não perder o rasto.
- Vistas: prateleira (frascos lado a lado), grelha de cards e lista densa. Filtros por segmento, família, estação, tier e estado.
- Valor total da coleção e custo médio por ml.

### 2. Segmentos ★

- **Nicho** ★, **Designer** ★ e **Árabe** ★ como divisão principal, cada um com forma e cor próprias.
- A considerar: **Indie/artesanal** e **Clones** (casas cujo catálogo é sobretudo inspirado noutros).

### 3. Valores ★

- Preço por tamanho (30/50/100 ml…), preço por ml, preço pago vs. preço de referência.
- Alertas de preço na lista de desejos («avisa-me abaixo de 260 €»).
- Orçamento mensal e quanto falta para o próximo desejo.
- Custo por uso: preço pago ÷ vezes usado. Mostra quais os frascos que já «se pagaram».

### 4. Dupes ★

- Ligação original ↔ alternativas, com **semelhança em %**, poupança e diferenças («mais fumado na saída, dura menos»).
- Semelhança votada pela comunidade ou pela própria pessoa depois de testar os dois.
- No card do original: «3 alternativas a partir de 35 €».

### 5. Tiers ★

- Tier list pessoal S–D, arrastável, por categoria (verão, escritório, noite, tudo).
- Tier da comunidade ao lado do pessoal, para ver onde a pessoa discorda.
- Destaque «High tier» ★ na montra e na pesquisa: os S e A sobem primeiro.

### 6. Composição ★

- Pirâmide olfativa: saída, coração e fundo, com as notas.
- Acordes principais em barras (frutado 100 %, fumado 72 %…).
- Família olfativa, perfumista, ano, concentração (EDC, EDT, EDP, Parfum, Extrait).
- Desempenho: longevidade, projeção, rasto, com escala própria e votos.
- Estação e ocasião ideais.

## Ideias extra

- **Diário de uso** (perfume do dia), com calendário e estatísticas: o que mais usa, o que está esquecido na prateleira.
- **Rotação sugerida** com base na meteorologia e na ocasião.
- **Layering**: combinações que a pessoa testou e gostou.
- **Lacunas na coleção**: «não tens nenhum aquático para o verão».
- **Recomendações** a partir dos S e A da pessoa e das notas em comum.
- **Comparador** de dois ou três perfumes lado a lado (pirâmide, acordes, preço por ml).
- **Montra partilhável**: link público da prateleira ou da tier list.
- **Leitura de código de barras** ou foto do frasco para adicionar depressa.
- **Recompensas** suaves: selos por famílias exploradas, «primeiro árabe», «100 usos».

## Dados

O catálogo é o ponto mais difícil.

- O Fragrantica e o Parfumo não têm API pública; copiar os seus dados vai contra os termos de uso. Não fazer scraping.
- Arranque proposto: catálogo próprio pequeno (100–300 perfumes mais populares por segmento), introduzido e revisto à mão, e criação de entradas pela pessoa.
- Mais tarde: contribuições da comunidade com moderação, ou licenciar uma base de dados.
- Preços: introdução manual primeiro; integração com lojas e afiliados só depois de validar.

## MVP proposto

1. Montra com estados (coleção, desejos, testados, amostras) e segmentos.
2. Ficha do perfume com pirâmide, acordes, família e concentração.
3. Preço pago, preço por ml, valor da coleção e preço-alvo nos desejos.
4. Tier list pessoal.
5. Dupes ligados à mão no catálogo inicial.

Fica para depois: comunidade, alertas automáticos de preço, recomendações, partilha.

## Decisões em aberto

- Plataforma: web/PWA primeiro, app móvel nativa, ou ambas?
- Só uso pessoal ao início ou já com contas e partilha?
- Verificação de disponibilidade do nome escolhido.
- Modelo de negócio: gratuito, premium (estatísticas, alertas), afiliados de lojas?
