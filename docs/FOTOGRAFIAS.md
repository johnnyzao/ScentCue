# Fotografias do catálogo

Primeira seleção de **47 fotografias** para as 5 381 fichas, incluindo 24 de frascos e 23 de embalagens. As fotografias ficam incluídas nos assets da app (cerca de 0,55 MB em WebP). Cada ficha identifica o tipo de imagem e permite consultar o autor, o original e a licença. Os três estudos visuais já existentes são distintos das fotografias. Onde não há nenhum dos dois, a app mostra uma silhueta ilustrativa.

## Fontes e critérios

- [Open Beauty Facts](https://world.openbeautyfacts.org/) · 38 fotografias CC BY-SA 3.0 com atribuição por produto. O [índice aberto do Openfume](https://stanczykwyatt.github.io/openfume/sources/) ajudou a localizar imagens, mas a correspondência foi cruzada com o registo do produto e revista visualmente.
- [Wikimedia Commons](https://commons.wikimedia.org/wiki/Commons:Licensing) · nove fotografias, cada uma com a sua própria licença e página de origem.
- Foram excluídas imagens de versões incertas, montagens, possíveis imagens de loja sem proveniência clara e imagens com o produto errado. A mesma fotografia não representa duas concentrações diferentes. O volume físico pode diferir do volume guardado pelo utilizador. Os ficheiros mantêm a composição da imagem de origem e só foram redimensionados e convertidos para WebP.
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
