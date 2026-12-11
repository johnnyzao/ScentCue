# Catálogo offline de Scent Cue

O catálogo é independente da coleção pessoal. O Flutter abre um ficheiro local depois de mostrar a prateleira e cria um índice de pesquisa em memória. Em Explorar, a lista só renderiza os resultados necessários para o ecrã. Não é feita nenhuma consulta a um fornecedor quando se pesquisa ou guarda um perfume.

## Instantâneo inicial

**5 381 fichas de 360 marcas**. São 5 379 fichas importadas (3 937 Openfume e 1 442 Scento) mais duas fichas locais que não tinham uma correspondência exata. Três outras fichas locais foram conciliadas com as importadas e mantiveram os identificadores originais.

- [Openfume](https://stanczykwyatt.github.io/openfume/sources/) · 5 380 registos no [índice aberto](https://stanczykwyatt.github.io/openfume/search-index.json), ODbL 1.0.
- [Scento Perfume Database](https://www.scento.com/perfume-database) · 1 479 registos no [instantâneo de 29/10/2026](https://github.com/Scento-com/perfume-dataset/tree/086769ecf1add770ea6646bd4d88d39f0e7cddeb), CC BY 4.0.
- [Aviso e atribuições](../app/assets/catalogue/NOTICE.txt). A base de dados combinada está disponível em [JSON](../app/assets/catalogue/catalogue.json) sob ODbL 1.0. Este aviso não abrange as imagens da app ou os inventários pessoais.

Não é um inventário mundial completo. A importação de dados não usa descrições promocionais, avaliações nem estimativas de acordes. A seleção de [fotografias](FOTOGRAFIAS.md) é independente e tem licenças próprias. Cada ficha importada tem a ligação para a fonte. Onde a fonte não indica concentração ou não há classificação de segmento/origem, esse campo permanece em aberto.

## Complementos revistos

A edição EDP de Coco Mademoiselle mantém o identificador do Openfume e inclui as cinco notas por fase confirmadas na [ficha portuguesa da Chanel](https://www.chanel.com/pt/perfumes/p/116420/coco-mademoiselle-eau-de-parfum-vaporizador/). O campo `noteSource` liga à ficha. A alteração é reproduzível em `add_reviewed_notes` e está incluída no JSON descarregável.

## Como se juntam os dados

1. Normalizar marcas e alguns nomes comprovados. A concentração integra a chave da versão. Diferentes volumes ou recargas não são novas versões.
2. Excluir conjuntos, recargas, cosmética que não seja perfume e registos do Openfume sem concentração, notas ou ano que permitam distinguir uma ficha de um acessório mal catalogado. O ficheiro regista os totais por regra.
3. Preferir o registo Scento quando ambas as fontes identificam a mesma marca, nome normalizado e concentração. Não preencher notas de uma versão concreta a partir de uma ficha genérica. Se já há versões identificadas, a ficha genérica com o mesmo nome não aparece como um perfume a mais.
4. Guardar a pirâmide (`pyramid`: `top`, `heart`, `base`) só quando a fonte separa as fases, hoje apenas no Scento. As notas do Openfume continuam numa lista simples e a ficha diz que a fonte não as separa. Uma nota que a fonte repete em duas fases aparece nas duas.
5. Manter segmento e país/tradição independentes. A classificação por defeito usa o tipo da casa do Scento onde existe, com algumas classificações editoriais referenciadas no ficheiro. `arabian` é uma tradição, não um segmento nem uma nota olfativa. Uma casa pode ter ambos os filtros e os dados permitem ajustar o segmento de uma linha.

## Regerar

Guardar uma cópia local de `houses.csv` e `perfumes.jsonl` da revisão Scento indicada acima e do índice Openfume. A revisão e as impressões digitais SHA-256 dos ficheiros usados estão no JSON. A importação não faz pedidos de rede.

```powershell
cd app
python tools/build_catalogue.py --scento-dir <pasta-dos-csv-e-jsonl> --openfume-index <search-index.json>
flutter test
```

Uma revisão futura deve conservar os identificadores já distribuídos quando para a mesma versão. O registo pessoal guarda também o nome e a marca, para continuar legível se uma referência deixar de estar presente numa atualização.
