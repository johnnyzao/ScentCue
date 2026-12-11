# Scent Cue · Estado da versão 1.0.0+2

11 de dezembro de 2026 · main · base e77cb6e · Windows · Flutter 3.50.1 · Dart 3.14.0

**Projeto completo · v1.0.0 no GitHub.** O trabalho terminou sem submissão às lojas. Os endereços locais pressupõem que iniciaste o servidor descrito no guia da aplicação. [Abrir a app local](http://127.0.0.1:8795/) · [Experiência e pesquisa](BRIEFING-LANCAMENTO.md) · [Configuração](../app/README.md) · [Backend](release/BACKEND.md) · [Fichas e imagens](release/README.md) · [Checklist](release/CHECKLIST.md).

A versão de teste abre sem conta nem exemplos. Experimenta adicionar uma amostra, registar «Usei hoje» e abrir o diário. Em Definições podes guardar uma cópia JSON, exportar CSV ou ver os exemplos isolados. Os preços pagos são teus. A versão local tem contas, ofertas de lojas, notificações e cobranças desativadas. Nenhum dado sintético é apresentado como oferta.

## Matriz de entrega

«Verificado» limita-se à prova indicada. «Implementado sem validação externa» significa que o código existe e o serviço real ou o equipamento continua por testar. «Bloqueado» identifica o que impede avançar para distribuição.

| Plataforma ou área | Estado | Evidência e alcance |
| --- | --- | --- |
| Flutter · núcleo comum | Verificado | 68 testes, análise sem problemas. Prateleira, Hoje, histórico, amostras e decants, desejos, descoberta, ligações privadas, comparação, cópias, migração e conflitos. [Testes](../app/test/) |
| Chrome · PT e EN | Verificado | Build web de distribuição, estados Dia e Noite. Registo sem rede depois de carregar a app, diário após recarregar e ciclo de exportação, limpeza e restauro JSON. [Capturas web](release/web-review/) |
| Persistência móvel | Verificado | SQLite em memória no computador. Leitura única de v1, perfis isolados, interrupção SQL durante a transferência e reversão da transação. [Teste](../app/test/sqlite_test.dart) |
| Android · APK de teste | Verificado | [APK debug](../app/build/app/outputs/flutter-apk/app-debug.apk) compilado. AAPT2 identificou pt.acorde.acorde, versão 1.0.0, código 2, mínimo 24 e alvo 36. ZIP alinhado a 16 KB e segmentos ELF de 64 bits do APK inspecionados. |
| Android · dispositivo e AAB | Bloqueado | Sem equipamento ou AVD instalado. A tentativa de release parou por ausência das quatro variáveis de assinatura. Repetir a verificação de 16 KB nos APKs derivados do AAB assinado e testar numa imagem de 16 KB. |
| iOS e iPadOS · projeto | Implementado sem validação externa | Família iPhone e iPad preservada, mínimo 15.0, ID pt.acorde.acorde. Ícones, arranque, idiomas, manifesto de privacidade e configuração opcional de APNs. Plists lidos e imagens inspecionadas. |
| iOS e iPadOS · arquivo e testes | Bloqueado | Sem macOS, Xcode, perfis ou equipamento disponíveis. Confirmar SDKs, APIs com motivo obrigatório, privacidade do arquivo, encriptação, Keychain, permissões e TestFlight. |
| Supabase · contratos locais | Verificado | PostgreSQL 17 isolado, seis testes Deno e verificação de tipos das seis funções. Isolamento, versões, titularidade e revogação, alertas e eliminação. [Testes](../supabase/tests/) |
| Conta, sincronização e Pro entre plataformas | Implementado sem validação externa | [Cliente](../app/lib/src/cloud.dart), [migrações](../supabase/migrations/) e [funções](../supabase/functions/). Faltam projeto real de teste, SMTP, StoreKit, Play Billing, notificações das lojas e reconciliação com transações verificadas. |
| Ofertas PT, EUR e alertas | Implementado sem validação externa | [Cliente](../app/lib/src/prices.dart), ingestão Awin, regras, eventos e fila FCM. Contrato sintético aprovado. A autorização de feed, correspondências reais, custos de entrega e testes APNs/FCM continuam pendentes. |
| Materiais bilingues | Verificado | Textos e limites das fichas, quatro PNG, 12 rotas, downloads e créditos, pedidos de eliminação simulados em Chrome a 320 px. [Guia](release/README.md) |
| Páginas públicas, formulários e capturas oficiais | Bloqueado | Faltam operador e contactos reais, prazos, domínio, validação jurídica, capturas nativas e contas das lojas. [Dados](release/DATA-DISCLOSURES.md) · [Revisão](release/REVIEW-EN.md) |

## Atualização visual e de movimento

A navegação recupera o movimento diagonal de 27 × 9 px lógicos, com um rasto luminoso e um impulso no ícone de chegada. A prateleira pessoal volta a ter a animação de entrada. O [estudo interativo do Armaf](http://127.0.0.1:8795/?perfume=armaf&motion=1) permite rodar o frasco e rever a sequência das notas. Em Definições → Movimento podes seguir o sistema, ativar o movimento completo ou reduzi-lo. A [revisão interativa](http://127.0.0.1:8795/?motion=menu) usa a app web local e os dados da mesma origem. Escolhe um separador e usa os controlos de tempo. O painel exige a opção de compilação web `--dart-define=SCENT_MOTION_REVIEW=true`. A configuração normal não o inclui.

A capa em marfim ou café combina a fotografia real com um cenário gerado em separado. [Referências e implementação](../app/README.md#movimento). A imagem de destaque abre diretamente a versão fotografada. Cada nota circular abre Explorar com o filtro correspondente. A primeira seleção de Explorar dá prioridade a frascos. A pesquisa por texto mantém a ordenação por relevância e o catálogo completo. Faltam direitos e imagens para concluir o objetivo de cobertura. Antes de distribuir, executar `python tools/audit_photos.py --release` em `app/`. [Relatório de fotografia](FOTOGRAFIAS.md)

## Decisões e limites

- O catálogo local contém 5 381 fichas de 360 marcas. A pesquisa aceita notas em PT e EN e distingue falta de dados. As recomendações de alternativas usam notas documentadas. A comparação mostra preços pagos e custo por ml quando há volume. As ofertas externas são consultadas na ficha. O pacote público inclui a [base derivada](../public/data/catalogue.json.gz), aviso e [créditos de 47 fotos](FOTOGRAFIAS.md). Há 24 frascos, 23 embalagens e 5 357 fichas por completar com fotografia do frasco. Rever os direitos comerciais de cada fotografia e dos três estudos de frasco antes da publicação.
- A versão gratuita inclui coleção, amostras, desejos, diário, sugestão, notas, comparação de dois, cópias e, com serviços ativos, sincronização, ofertas e um alerta. Pro acrescenta a terceira coluna, classificações por ocasião, rotação por ocasião, utilização e custo, até 20 alertas e histórico autorizado. Produto de compra única `scent_cue_pro`. **29,99 €** é a hipótese portuguesa. A app mostra o preço fornecido pela loja. Ver [cenários mensais](release/BACKEND.md#orçamento-de-ensaio-a-36-meses).
- A sincronização usa documentos por conta, versão no servidor e uma base de comparação local. A ausência de uma entrada que existia na base regista a eliminação. O documento local conserva alterações pendentes. Não há um registo de operações individuais. Limite atual de 4 MB por documento no serviço. Medir tráfego e testar coleções grandes antes de ativar. A união transfere os dados locais após confirmação. Conflitos preservam uma cópia em arquivo. Sair remove a cache e exige a resolução de pendências. O restauro de uma cópia JSON mantém o registo local ativo e arquiva divergências sem duplicar o mesmo conflito.
- A app usa SQLite no telemóvel. A revisão web usa armazenamento por origem, sem a mesma garantia de transação entre chaves. A versão v1 mantém-se como origem de migração. As cópias não incluem sessão nem direitos Pro. Ficheiros exportados contêm dados privados em claro.
- O acesso Pro nativo tem cache local de até 72 horas após validação. Uma compra de convidado é vinculada por restauro explícito na loja de origem com a conta escolhida. As regras de alerta de convidado pertencem à sessão anónima e não migram automaticamente. Uma falha ao encerrar um alerta após a compra do frasco exige revisão manual. Confirmar estes percursos antes de divulgação.
- O teste de preço usou EDP de 50 ml com teto de 65 € entregue. EDT de 100 ml a 49 €, portes desconhecidos e falta de stock ficaram de fora. A descida de 69 € para 62 € + 2 € produziu um único evento de 64 € após repetição. Fonte comercial por aprovar. A integração CJ/Notino depende do acesso e da especificação do parceiro.
- Em Chrome foram revistos layouts de 320 até 1 024 px, incluindo exemplos e Pro indisponível. Teste de widgets a 320 px com escala de texto 1,6 e movimento reduzido. O ensaio automatizado atrasa o catálogo 1,2 s. Numa execução de testes Flutter, leitura e índice levaram 273 ms, dez pesquisas 44 ms e a rotação de 2 000 exemplares 15 ms. Valores pontuais do computador. Medir arranque, memória e frames em aparelhos reais. Faltam VoiceOver, TalkBack e auditoria de contraste completa.

## Reproduzir

Antes das alterações correram `flutter pub get`, `flutter analyze` e 52 testes. Na versão atual, em `app/`, formatar apenas fontes alteradas, depois executar os comandos abaixo. Para os testes de navegador, instalar Playwright e Chrome ou definir `SCENT_CUE_PLAYWRIGHT` com o caminho local do módulo. Para os materiais usar também Python e Pillow.

~~~powershell
flutter pub get
flutter analyze --no-pub
flutter test --no-pub -r expanded
flutter build apk --debug --no-pub
flutter build web --no-pub --no-web-resources-cdn --web-content-hash --output ../.artifacts/preview-home
python -m http.server 8795 --bind 127.0.0.1 --directory ../.artifacts/preview-home
~~~

Num segundo terminal em `app/`:

~~~powershell
node tools/check_web.cjs
node ../docs/release/verify_materials.cjs
flutter devices
flutter emulators
~~~

O teste web aceita `--capture` para atualizar as referências internas. O [teste nativo](../app/integration_test/collection_test.dart) aguarda um dispositivo com `flutter test integration_test/collection_test.dart -d ID_DO_DISPOSITIVO`. Os comandos PostgreSQL e Deno estão no [guia de operações](release/BACKEND.md#exercitar-em-isolamento).

## Ordem para desbloquear a distribuição

1. **Titular** · Confirmar nome, IDs existentes, países, titularidade, operador, contactos, domínio, direitos do catálogo, acordos e acesso às duas consolas. Obter permissão escrita para preços, histórico e alertas. Guardar credenciais em gestores de segredos.
2. **Operações** · Criar ambiente de ensaio separado, aplicar migrações e funções, configurar SMTP, modelos de email, URL HTTPS, tarefas e notificações. Gerar as páginas com dados confirmados. Testar registo, recuperação, saída com edição pendente, duas contas, eliminação pela app e pelo site e restauro após reinstalação.
3. **Produto e engenharia** · Rever mapeamentos do feed e portes por região. Configurar o produto de teste em ambas as lojas. Testar iPhone → conta → Android e o inverso, compra pendente, cancelada, repetida, colisão de titular, restauro offline, reembolso, perda de Pro e escolha do alerta gratuito. Validar um alerta real com a app fechada e com notificações recusadas. Manter funcionalidades sem prova externa desativadas e rever as fichas em conformidade.
4. **Distribuição** · Configurar assinatura de envio Android e Apple em macOS. Produzir AAB e IPA, confirmar versões das dependências nativas e executar o teste em equipamento. Após autorização, testar no canal interno e TestFlight, obter capturas por dispositivo e idioma, validar privacidade, acessibilidade e requisitos vigentes. Fechar a [checklist](release/CHECKLIST.md) antes de pedir autorização de submissão.

## Atualização e recuperação

Incrementar o número da build. Preservar identificadores e testar atualizações com uma cópia v1 e uma v2. Fazer backup do servidor, aplicar mudanças compatíveis primeiro em ensaio, validar contas e compras e só depois atualizar os clientes. Antes de ativar uma fonte, verificar a última importação e a idade dos preços. Acompanhar falhas de email, sincronização, validação das compras, reconhecimentos pendentes e fila de alertas. Em incidente suspender a fonte ou tarefa afetada, preservar alterações locais, restaurar a última cópia íntegra e reconciliar compras e eliminações antes de retomar. Para voltar a uma versão móvel anterior distribuir uma compilação corrigida com número superior e compatibilidade com os documentos já criados. Ver [monitorização e recuperação](release/BACKEND.md#monitorização-e-recuperação).

O código e a demonstração web estão na [release v1.0.0](https://github.com/johnnyzao/ScentCue/releases/tag/v1.0.0). Não houve contratação, ativação de vendas ou submissão às lojas.