# Scent Cue · Flutter 1.0.0+2

Scent Cue é uma app de coleção de perfumes para Android e iOS. A versão local permite testar a coleção sem conta. Vê o [estado da versão](../docs/ESTADO-LANCAMENTO.md) antes de preparar uma distribuição.

## Experimentar

A partir de `app/`, com Flutter 3.50 ou compatível:

```powershell
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d ID_DO_DISPOSITIVO
flutter test integration_test/collection_test.dart -d ID_DO_DISPOSITIVO
```

Em iOS é preciso macOS com Xcode. Para rever no Chrome, usa `flutter run -d chrome` ou recompila a preview:

```powershell
flutter build web --no-web-resources-cdn --web-content-hash --output ../.artifacts/preview-home
python -m http.server 8795 --bind 127.0.0.1 --directory ../.artifacts/preview-home
```

Abre [a preview local](http://127.0.0.1:8795/index.html). Serve-a por HTTP para o Flutter poder carregar o renderer e os recursos locais.

## Coleção e catálogo

- **Prateleira**, **Explorar** e **Desejos** mantêm as respetivas posições. Na prateleira, tocar no frasco abre a ficha e assinala a seleção no regresso.
- **Adicionar** deixa escolher um perfume do catálogo ou registar um manualmente. Os registos podem ir para Coleção ou Desejos, com volume opcional. Em Explorar, a ficha também permite iniciar o registo.
- A coleção começa vazia. Experimenta os exemplos nas definições. Em Hoje, regista um uso, desfaz ou abre o diário para editar a data. O arquivo permite recuperar exemplares.
- A app usa SQLite no telemóvel e preferências por origem no browser. A primeira leitura converte `acorde.entries.v1` para um documento v2. Guarda uma cópia JSON antes de trocar de aparelho. O CSV serve para leitura. As cópias contêm dados privados em claro.
- Com conta e consentimento, a coleção passa do convidado para o perfil sincronizado. O documento local e a última versão aceite permitem conciliar alterações e detetar eliminações. As versões em conflito ficam arquivadas. Resolve pendências antes de sair.
- **Explorar** pesquisa o catálogo offline e combina filtros de marca, segmento e origem ou tradição. O catálogo vem de exportações licenciadas do Scento e do Openfume, não de scraping do Fragrantica ou Parfumo. A fonte pode ser consultada por ficha. O filtro **Com fotografia** mostra as imagens acompanhadas de [créditos e licença](../docs/FOTOGRAFIAS.md). A lista dá prioridade às fotografias de frascos. As embalagens e os estudos 3D são identificados na ficha. Mantêm-se pesquisáveis as edições sem fotografia.
- EDT, EDP, Parfum e outras concentrações confirmadas são versões distintas. 50 ml e 100 ml são tamanhos do registo pessoal e não duplicam a pesquisa. Quando os dados não identificam segmento, concentração ou origem, esses campos ficam por confirmar.
- Guarda o preço pago em EUR e o volume por exemplar. As ofertas externas só aparecem com fontes configuradas para Portugal. Os alertas de convidado pertencem à sessão anónima. Recria-os na conta antes de mudar de dispositivo.
- Os identificadores já guardados continuam válidos. O catálogo não altera os registos pessoais. Vê a [origem, regras de importação e licença dos dados](../docs/CATALOGO.md).

## Configuração por ambiente

Por omissão, a app usa o modo local. Copia [config.example.json](config.example.json) para `config.sandbox.json` e cria ficheiros distintos por plataforma e ambiente, ignorados pelo Git. Todos os valores da app são públicos. Chaves administrativas, certificados privados, segredos de pagamento e de tarefas ficam no [servidor](../docs/release/BACKEND.md).

- Para ativar contas, define `SUPABASE_URL` e `SCENT_SITE` em HTTPS e `SUPABASE_PUBLISHABLE_KEY` com a chave pública. O site deve servir os [caminhos bilingues](../docs/release/README.md) na raiz. Instala as migrações e funções, configura os modelos de email, a confirmação e o acesso anónimo. A recuperação usa um código. Em desenvolvimento usa um ambiente isolado com HTTPS.
- Ativa `SCENT_OFFERS` apenas quando houver ofertas autorizadas. Para notificações ativa também `SCENT_PUSH` e preenche as quatro opções `SCENT_FIREBASE_*` da app nativa correspondente. Configura FCM, APNs e a capacidade Push Notifications. No Xcode usa `SCENT_ENTITLEMENTS=Runner/Push.entitlements` e `SCENT_APS_ENVIRONMENT=development` ou `production` conforme o perfil.
- `SCENT_SALES` controla novas compras. O produto `SCENT_PRODUCT` tem de coincidir com `SC_PRO_PRODUCT_ID` e as duas lojas. A referência de 29,99 € não substitui o preço devolvido pela loja. A última validação positiva do servidor pode manter o acesso Pro no dispositivo até 72 horas sem rede. Para vincular uma compra de convidado, entra na conta e restaura-a na plataforma de origem.
- A assinatura de distribuição Android lê `SCENT_KEYSTORE` (caminho absoluto), `SCENT_STORE_PASSWORD`, `SCENT_KEY_ALIAS` e `SCENT_KEY_PASSWORD` do ambiente. Nunca uses a chave de debug na distribuição. Em macOS configura a equipa e os perfis no Runner. Confirma a titularidade dos IDs antes de criar registos nas lojas.

~~~powershell
flutter run --dart-define-from-file=config.sandbox.json -d ID_DO_DISPOSITIVO
flutter build appbundle --release --dart-define-from-file=config.android.json
flutter build ipa --release --dart-define-from-file=config.ios.json
~~~

## Frascos e paleta

Os frascos são estudos aproximados a partir de referências de [Armaf](https://armaf.com/products/club-de-nuit-intense-for-man), [Hermès](https://www.hermes.com/uk/en/product/terre-d-hermes-eau-de-toilette-V107188V0/) e [Creed](https://creedboutique.com/products/aventus).

A montra do Club de Nuit Intense Man combina uma cena fixa com 60 ângulos horizontais renderizados no Blender, incluindo reflexos quentes no vidro e detalhes do metal. Arrasta na horizontal dentro da montra para rodar. Na vertical, a ficha continua a deslocar-se. As setas do teclado funcionam quando o visor tem foco. Os restantes frascos com estudo visual mantêm três ângulos de imagem, acessíveis pelo mesmo gesto.

Para regenerar o estudo do Club de Nuit com Blender 4.5 e Pillow, usa uma pasta de trabalho isolada e depois elimina-a:

```powershell
blender -b --python-exit-code 1 --python tools/render_turntable.py -- <pasta-de-fotogramas>
python tools/pack_turntable.py <pasta-de-fotogramas> assets/bottles/turntable
```

O procedimento anterior, `tools/render_bottles.py`, continua disponível para os estudos de três ângulos.

Os temas Dia e Noite usam marfim, café e dourado em [steel_theme.dart](lib/src/steel_theme.dart). A tipografia local preserva as licenças OFL em [assets/fonts](assets/fonts/).

**Newsreader** em romano e itálico dá forma ao nome e aos títulos. **Manrope** fica na navegação, nos filtros, nas notas e nos volumes. A mudança de nome preserva os identificadores nativos e a chave local da coleção.

A capa inspira-se no enquadramento do [Velora](https://pt.pinterest.com/pin/1148206867534463380/), nas categorias por ingrediente do [Éclat](https://pt.pinterest.com/pin/1148206867534463578/) e na luz do [Aurelia](https://pt.pinterest.com/pin/1148206867534464086/). As imagens destes pins ficam fora da app. O cenário de seda, flores e pedra em `assets/bottles/atelier.jpg` foi gerado sem produtos. A app compõe as fotografias de catálogo sobre o cenário e mostra os originais e os créditos nas fichas. Ao mudar uma fotografia, revê as coordenadas de recorte em `atelier.dart`.

## Movimento

- Em Definições → Movimento escolhe Sistema, Completo ou Reduzido. Para rever o menu com pausa, repetição, velocidade e linha do tempo, junta `--dart-define=SCENT_MOTION_REVIEW=true` ao build web local e abre [o modo de revisão](http://127.0.0.1:8795/?motion=menu). Usa esta opção apenas na revisão interna.

- A barra inferior adapta o **Rasto de luz** do Natal a Dois. O indicador encolhe na origem, a centelha percorre a barra e um halo com um pequeno impulso do ícone marca a chegada. A mesma linha do tempo conduz a entrada diagonal do ecrã (27 × 9 px lógicos), sem reiniciar pesquisa ou scroll. Uma troca demora 570 ms entre vizinhos e 630 ms entre extremos. Se houver outro toque durante a troca, a centelha retoma da posição visível.
- O frasco responde à pressão e abre a ficha com a transição partilhada existente. O título da ficha assenta depois do início do movimento, sem deslocar o destino do frasco.
- A escolha no formulário tem um assentamento curto. O novo registo tem uma revelação de 620 ms na sua posição na prateleira e um visto junto à confirmação. Só acontecem depois de guardar e mostrar o registo no destino.
- Os componentes partilhados respondem conforme a frequência da ação. Os botões e os ícones respondem no toque, em 65 ms. Os menus abrem em 170 ms. Os modais assentam em 230 ms. Uma decisão importante leva 300 ms. A confirmação de um perfume guardado desenha o visto em 460 ms e só aparece depois de guardar. Uma falha ao guardar ou ao ler mostra o aviso no lugar, sem abanar o ecrã. Os filtros de Explorar abrem numa folha que assenta contra a margem. Enquanto o catálogo completo abre, a seleção local continua utilizável e só a linha de estado mostra a espera. O [inventário](../identity/COMPONENTS.md) separa o que está na app do que está só na bancada.
- A leitura da coleção mostra a **Prova em papel** apenas se a espera passar os 120 ms. Os dados substituem o papel assim que chegam.
- A ficha abre em 1,5 s: o próprio frasco viaja da prateleira até à montra em arco, abranda e assenta suavemente. A luz da montra acompanha a chegada e dissipa-se ao longo de 2,3 s. As notas entram por fila à medida que ficam visíveis, em 1,7 s por fila, com 280 ms entre o primeiro e o segundo cartão, um assentar lento e um brilho discreto. Em debug ou na compilação web de revisão, a [ficha de teste de movimento](http://127.0.0.1:8795/index.html?perfume=armaf&motion=1) permite rever a sequência, pausar, percorrer a linha temporal e ver em câmara lenta.

