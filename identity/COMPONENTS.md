# Scent Cue · componentes partilhados

A biblioteca de componentes de Scent Cue vive em [Flutter](../app/lib/src/components/). Usa Aço e ardósia em Dia e Noite. Newsreader Medium nos títulos, Manrope nos controlos. Os frascos conservam o protagonismo. Nos controlos, o movimento nasce no ponto de ação e termina quando o novo estado fica legível.

A [bancada interativa](index.html#componentes) usa os mesmos widgets da app com dados de demonstração. Para a recompilar, corre em `app/`:

```powershell
flutter build web --target lib/component_gallery.dart --no-web-resources-cdn --web-content-hash --base-href /.artifacts/preview-identity-components/ --output ../.artifacts/preview-identity-components
```

Serve a raiz do projeto por HTTP para usar a galeria e a bancada na mesma origem.

O [inventário do BitBuddies](../../bitbuddies/identity/componentes/README.md) é a referência de interação. Esta adaptação não depende do seu código, fontes ou imagens.

## Inventário

O movimento vive no código partilhado, em [component_motion.dart](../app/lib/src/components/component_motion.dart). A bancada usa os mesmos widgets. Cada gesto passa por contacto, resposta e assentamento. A antecipação fica para os acontecimentos raros. Quanto mais frequente a ação, mais curta a resposta.

| Família | Componente | Movimento | Na app | Só na bancada |
| --- | --- | --- | --- | --- |
| R01 · Botões e ícones | Tema de `FilledButton`, `OutlinedButton`, `TextButton` e `IconButton` | Pressão de 2 px em 65 ms e recuperação em 105 ms. Texto com 1,5 px. Ícone com 1 px e 10% de compressão. O alvo de toque não se move. O ripple simples substitui as partículas do `InkSparkle`. | Todos os botões | Contador de toques rápidos, ícone fixável |
| R01 · Menus e caixas ancoradas | `ScentCueMenu`, `ScentCuePopover`, `ScentCueAnchor` | Menu em 170 ms, de −5 px a +1 px e assentamento. Saída em 110 ms. A escolha aplica-se antes de fechar e o foco regressa logo ao botão. Setas, Home e End percorrem as opções e saltam as indisponíveis. Enter escolhe. Escape, Tab e um toque fora fecham. A caixa ancorada usa a superfície de 230 ms. | — | Ordenar, Fonte da ficha |
| R02 · Campos e pesquisa | `ScentCueSearchField`, `TextFormField` | O botão de limpar aparece em 150 ms. Foco e erro mantêm contorno e texto, sem abanar o campo. Escape limpa a pesquisa. | Explorar, Adicionar, filtro de marcas | Pesquisa com vazio, campos desativados |
| R02 · Select | `DropdownMenu` com o tema comum | A lista do Flutter, com a superfície e o contorno de Scent Cue | — | Segmento |
| R01 · Interruptor | `Switch` com o tema comum | A pega leva um visto ou um traço, para o estado não depender só da cor | — | Só com fotografia |
| R04 · Segmentos | `ScentCueSegments` | O estado muda no toque. O rótulo desliza 6 px e assenta em 190 ms. Em larguras estreitas, as opções empilham-se. | Catálogo/Manual, Coleção/Desejos | Dia/Noite, resultados simulados |
| R04 · Slider | `ScentCueSlider` | A pega segue o gesto sem atraso. Só o número assenta, 105 ms depois de largar. | — | Volume do frasco |
| R01 · Scroll | `Scrollbar` com o tema comum | Ao agarrar, a face comprime 20% e a lista segue a posição real | Listas com barra | Lista de notas |
| R04 · Progresso | `ScentCueProgress` | A barra desloca-se em 230 ms. Só o fim real dispara um brilho de 520 ms, depois da chegada. Nunca avança sozinha. Sem tarefas, a barra não aparece. | — | Revisão de amostras |
| R02 · Espera | `ScentCueWaitIndicator`, `ScentCueSpinner` | Sem sinal antes de 120 ms. Depois, um arco de 900 ms que corta quando a resposta chega. | A guardar, A abrir o catálogo | Espera rápida e lenta |
| R02 · Skeleton | `ScentCueShimmer`, `ScentCueBone`, `ScentCueResultSlot` | Uma só passagem de 1250 ms pelo cartão inteiro, na geometria do conteúdo. O conteúdo entra em 160 ms no mesmo espaço, sem ressalto. | — (a coleção usa a Prova em papel) | Skeleton e indicador com a mesma latência, atualização com dados anteriores |
| R03 · Modais e folhas | `showScentCueDialog`, `showScentCueSheet` | Modal em 230 ms, de 9 px a −1 px e assentamento. Saída em 125 ms. A folha sobe em 280 ms e assenta contra a margem. | Ficha, fontes do catálogo, filtros de Explorar | Notas, segmento |
| R03 · Decisões | `showScentCueDecision` | 300 ms. Recolhe-se antes de subir e assenta com um reflexo localizado. O foco começa em Cancelar e Enter nunca confirma por engano. Devolve `true` só com a escolha explícita. | — | Repor bancada |
| R03 · Barra não modal | `ScentCueBar` | Entrada de 260 ms e saída de 125 ms. Uma interrupção continua a partir da pose visível. O resto da interface continua ativo. | — | Seleção |
| R03 · Avisos | `ScentCueNotice` | O vazio sobe e assenta em 260 ms. A falha usa a mesma entrada e um ícone que recolhe e se ergue em 340 ms, com contorno e texto próprios. Não há deslocação lateral. | Explorar sem resultados, coleção ilegível, falha ao guardar | Vazio, falha e nova tentativa |
| Confirmação | `ScentCueConfirmation`, `showScentCueConfirmation` | 460 ms. O anel fecha e o visto pousa. Só se monta depois de a gravação terminar. | Perfume guardado ou movido | Gravação simulada com sucesso e falha |

`ScentCueTag` é a etiqueta de leitura das notas olfativas. Não a usar como botão nem como substituto de texto de estado. Quotas ficam no BitBuddies. O arranque de Scent Cue usa `CollectionLoadingStage`.

Os controlos frequentes têm uma altura mínima alvo de 48 px lógicos. Controlo, superfície e etiqueta usam raios de 12, 22 e 999, respetivamente. As transições dos componentes não substituem a animação da navegação ou dos frascos.

## Contratos

- A animação nunca atrasa um resultado. A escolha, o valor e o foco mudam no contacto. Os efeitos acompanham a mudança, sem a adiar.
- O movimento representa estados reais. Não confirma uma gravação por acabar, não inventa percentagens e não prolonga a espera para completar um ciclo.
- Respostas antigas não substituem o estado atual. Uma falha mostra o que aconteceu e como recuperar.
- Só a seleção se desloca de lado. Avisos e falhas não abanam. Nos controlos frequentes não há som nem partículas.
- O movimento está sempre ativo, em Dia e Noite. Por decisão do projeto, não há modo de movimento reduzido nem dependência de `disableAnimations`. Os controladores usam `AnimationBehavior.preserve`.

## Mesa de motion

A mesa da bancada põe os componentes reais numa linha do tempo comum (`ScentCueScrub`). Cada estudo mostra a frequência, as fases e os tempos em milissegundos: Pressão, Seleção, Menu, Superfície, Decisão, Aviso, Falha, Confirmação, Progresso e Espera. Usa Repetir, Pausar, o cursor temporal, os saltos de fase e as velocidades 1×, ½× e ¼×. Desliga o reflexo para comparar só a trajetória. Recuar reproduz o mesmo fotograma. Com a mesa parada, o brilho e o arco também param.

As oito secções da bancada mostram os componentes em contexto: toques rápidos, teclado nos menus, pesquisa sem resultados, campos desativados, espera rápida e lenta, skeleton e indicador com a mesma latência, vazio, falha e nova tentativa, e uma gravação simulada que só confirma no fim. «Repor bancada» pede confirmação. Nenhum ensaio grava na coleção.
