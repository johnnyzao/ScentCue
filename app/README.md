# Scent Cue · protótipo Flutter

Scent Cue é uma app de coleção de perfumes para Android e iOS. A preview em Chrome corre o mesmo código Flutter, à largura de telemóvel.

## Experimentar

A partir de `app/`, com Flutter 3.50 ou compatível:

```powershell
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <dispositivo>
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
- Os exemplos estão assinalados. Os novos registos são guardados no dispositivo com `SharedPreferencesAsync`. No Chrome ficam associados ao perfil e à origem da preview. Não há sincronização, backend ou contas.
- **Explorar** pesquisa o catálogo offline e combina filtros de marca, segmento e origem ou tradição. O catálogo vem de exportações licenciadas do Scento e do Openfume, não de scraping do Fragrantica ou Parfumo. A fonte pode ser consultada por ficha. O filtro **Com fotografia** mostra as imagens acompanhadas de [créditos e licença](../docs/FOTOGRAFIAS.md). As restantes entradas conservam o estudo de frasco, quando existe, ou uma silhueta identificada como ilustrativa.
- EDT, EDP, Parfum e outras concentrações confirmadas são versões distintas. 50 ml e 100 ml são tamanhos do registo pessoal e não duplicam a pesquisa. Quando os dados não identificam segmento, concentração ou origem, esses campos ficam por confirmar.
- A ficha liga para uma pesquisa Google com a marca, o perfume e, quando conhecidos, a concentração e o volume. A app não mostra nem pede preços. Preços antigos permanecem nos registos locais, sem aparecer na interface.
- Os identificadores já guardados continuam válidos. O catálogo não altera os registos pessoais. Vê a [origem, regras de importação e licença dos dados](../docs/CATALOGO.md).

## Frascos e paleta

Os frascos são estudos aproximados a partir de referências de [Armaf](https://armaf.com/products/club-de-nuit-intense-for-man), [Hermès](https://www.hermes.com/uk/en/product/terre-d-hermes-eau-de-toilette-V107188V0/) e [Creed](https://creedboutique.com/products/aventus).

A montra do Club de Nuit Intense Man combina uma cena fixa com 60 ângulos horizontais renderizados no Blender, incluindo reflexos quentes no vidro e detalhes do metal. Arrasta na horizontal dentro da montra para rodar. Na vertical, a ficha continua a deslocar-se. As setas do teclado funcionam quando o visor tem foco. Os restantes frascos com estudo visual mantêm três ângulos de imagem, acessíveis pelo mesmo gesto.

Para regenerar o estudo do Club de Nuit com Blender 4.5 e Pillow, usa uma pasta de trabalho isolada e depois elimina-a:

```powershell
blender -b --python-exit-code 1 --python tools/render_turntable.py -- <pasta-de-fotogramas>
python tools/pack_turntable.py <pasta-de-fotogramas> assets/bottles/turntable
```

O procedimento anterior, `tools/render_bottles.py`, continua disponível para os estudos de três ângulos.

Aço e ardósia define Dia e Noite em [steel_theme.dart](lib/src/steel_theme.dart). A tipografia local preserva as licenças OFL em [assets/fonts](assets/fonts/).

**Newsreader Medium** está no nome e nos títulos. **Manrope** fica na navegação, nos filtros, nas notas e nos volumes. A mudança de nome preserva os identificadores nativos e a chave local da coleção.

## Movimento

- A barra inferior adapta o **Rasto de luz** do Natal a Dois. O indicador encolhe na origem, a centelha percorre a barra e um halo com um pequeno impulso do ícone marca a chegada. A mesma linha do tempo conduz a entrada lateral do ecrã, sem reiniciar pesquisa ou scroll. Uma troca demora 570 ms entre vizinhos e 630 ms entre extremos. Se houver outro toque durante a troca, a centelha retoma da posição visível.
- O frasco responde à pressão e abre a ficha com a transição partilhada existente. O título da ficha assenta depois do início do movimento, sem deslocar o destino do frasco.
- A escolha no formulário tem um assentamento curto. O novo registo tem uma revelação de 620 ms na sua posição na prateleira e um visto junto à confirmação. Só acontecem depois de guardar e mostrar o registo no destino.
- Os componentes partilhados respondem conforme a frequência da ação. Os botões e os ícones respondem no toque, em 65 ms. Os menus abrem em 170 ms. Os modais assentam em 230 ms. Uma decisão importante leva 300 ms. A confirmação de um perfume guardado desenha o visto em 460 ms e só aparece depois de guardar. Uma falha ao guardar ou ao ler mostra o aviso no lugar, sem abanar o ecrã. Os filtros de Explorar abrem numa folha que assenta contra a margem. Enquanto o catálogo completo abre, a seleção local continua utilizável e só a linha de estado mostra a espera. O [inventário](../identity/COMPONENTS.md) separa o que está na app do que está só na bancada.
- A leitura da coleção mostra a **Prova em papel** apenas se a espera passar os 120 ms. Os dados substituem o papel assim que chegam.
- A ficha abre em 1,5 s: o próprio frasco viaja da prateleira até à montra em arco, abranda e assenta suavemente. A luz da montra acompanha a chegada e dissipa-se ao longo de 2,3 s. As notas entram por fila à medida que ficam visíveis, em 1,7 s por fila, com 280 ms entre o primeiro e o segundo cartão, um assentar lento e um brilho discreto. A [ficha de teste de movimento](http://127.0.0.1:8795/index.html?perfume=armaf&motion=1) permite rever a sequência, pausar, percorrer a linha temporal e ver em câmara lenta.

