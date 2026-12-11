# Fotografias do catálogo

**Versão v1.0.0 · 5 381 fichas, 24 fotografias de frascos e 23 de embalagens.** Faltam 5 357 fotografias de frascos. As 48 candidatas com direitos por confirmar ficaram fora do Git, da demonstração e das capturas.

## Recuperar as candidatas em privado

O [manifesto de revisão](../app/tools/pending_photo_sources.json) preserva as 48 ligações originais, o identificador da edição, o autor indicado, a licença declarada e a impressão SHA-256 de cada WebP local. A partir de `app/`, com Python 3 e Pillow instalados, usa uma pasta de trabalho isolada.

```sh
python tools/build_bottle_photos.py stage --plan tools/pending_photo_sources.json --staging ../.artifacts/photo-review
```

O comando tenta obter as imagens de origem e prepara as cópias de revisão. Os endereços podem mudar ou deixar de funcionar. A versão do codificador também pode afetar o SHA-256. Compara os ficheiros com `webpSha256`, verifica cada edição e confirma os direitos antes de qualquer redistribuição. A aplicação não lê esta pasta.

## Fotografias incluídas

As capas e miniaturas usam fotografias do frasco da edição correspondente. A ficha distingue uma fotografia de embalagem. Quando falta a fotografia, a app mantém a pesquisa e os registos pessoais e indica a falta na ficha. O estudo 3D das três referências originais está identificado à parte. Os exemplos ilustram o movimento. Não são usados como fotos de catálogo.

## Revisão de fontes

- **Open Beauty Facts**. O ensaio de dezembro cruzou 464 resultados da categoria perfumes com os nomes, marcas e concentrações do inventário. Das 61 novas candidatas, 59 abriram para inspeção visual e 48 entraram na revisão local. Algumas têm aspeto de fotografia comercial. O crédito do colaborador e a licença indicada pela plataforma não comprovam, por si sós, que o colaborador é titular. Conservar `rightsReview` até documentar a autorização ou retirar o ficheiro antes da distribuição. [Política de contribuições](https://support.openfoodfacts.org/help/en-gb/9-open-food-facts/27-can-i-add-product-pictures-or-data-from-the-manufacturer-s-site-shopping-sites-or-other-sites)
- **Wikimedia Commons e Openfume**. A [página de fontes](https://stanczykwyatt.github.io/openfume/sources/) separa os factos e a licença de cada imagem. A disponibilidade de dados sobre o perfume não garante fotografia reutilizável.
- **OurScent**. O [registo de direitos](https://intelligence.ourscent.online/en/docs/data-rights) reserva imagens de frasco a consultas individuais pela API. Seria preciso acordar a utilização offline e verificar as edições efetivamente cobertas.
- **Fragella**. A [API](https://api.fragella.com/docs.html) requer uma chave e os [termos](https://api.fragella.com/terms-of-use.html) condicionam o armazenamento em massa ao plano autorizado. Não houve adesão, contratação ou importação.
- **Próxima fonte prioritária**. Pedir a marcas e distribuidores uma amostra de catálogo com fotografia original, marca, designação, edição, concentração, GTIN, créditos, territórios, prazo e autorização para app comercial, miniaturas, armazenamento offline e materiais das lojas. Comparar a amostra com a lista em falta. Bloquear associações ambíguas, verificar as imagens individualmente e retirar as que deixem de estar autorizadas.

Em `app/`, usa `python tools/audit_photos.py` para contar os estados e detetar IDs, créditos ou imagens em duplicado. A opção `--csv CAMINHO_NOVO` produz a lista de trabalho para obter imagens. A opção `--release` devolve erro enquanto faltarem frascos ou houver direitos marcados para revisão. Esta validação deve ser executada antes das builds para as lojas. O APK debug e o servidor local são para avaliação interna.

## Seleção inicial de 47 fotografias

- [Open Beauty Facts](https://world.openbeautyfacts.org/) · 38 fotografias CC BY-SA 3.0 com atribuição por produto. O [índice aberto do Openfume](https://stanczykwyatt.github.io/openfume/sources/) ajudou a localizar imagens, mas a correspondência foi cruzada com o registo do produto e revista visualmente.
- [Wikimedia Commons](https://commons.wikimedia.org/wiki/Commons:Licensing) · nove fotografias, cada uma com a sua própria licença e página de origem.
- Foram excluídas imagens de versões incertas, montagens, possíveis imagens de loja sem proveniência clara e imagens com o produto errado. A mesma fotografia não representa duas concentrações diferentes. O volume físico pode diferir do volume guardado pelo utilizador. Os ficheiros foram redimensionados e convertidos em WebP. A capa e as montras aplicam recortes de apresentação em Flutter. A ficha mostra a fotografia inteira e os créditos.
- A [atribuição completa](../app/assets/catalogue/photos.json) não faz parte da licença ODbL da base de dados de perfumes. Não se recolheram fotografias do Fragrantica ou do Parfumo.

## Atualizar a seleção

Usar uma pasta temporária isolada. Nessa pasta, guardar o `search-index.json` do Openfume e um array `obf-products.json` com os produtos devolvidos pelo [endpoint oficial](https://world.openbeautyfacts.org/api/v2/search?categories_tags_en=perfumes&page_size=100). Percorrer as páginas e conservar `code,product_name,brands,categories_tags,image_front_url,images`. Usar Python com Pillow.

```powershell
cd app
python tools/build_bottle_photos.py plan --openfume-index <indice.json> --obf-products <produtos.json> --commons tools/bottle_photo_commons.json --output <candidatas.json>
python tools/build_bottle_photos.py stage --plan <candidatas.json> --staging <pasta-imagens>
python tools/build_bottle_photos.py package --plan <candidatas.json> --staging <pasta-imagens> --reviewed tools/bottle_photo_review.json --output <pasta-final>
```

Rever origens, variantes e conteúdos antes de alterar `bottle_photo_review.json`. A publicação é por identificador estável, com classificação explícita como `frasco` ou `embalagem`. Sincronizar o manifesto e a pasta `photos/` da seleção final com `app/assets/catalogue/` e correr os testes. Não acrescentar um pedido de imagens em tempo de utilização da app.
