# Operação do backend do Scent Cue

O backend usa Supabase Auth, PostgreSQL 17 e seis Edge Functions. A app de convidado guarda a coleção no dispositivo. Uma conta de email confirmado ativa a sincronização. Uma sessão anónima pode obter alertas e validar uma compra da mesma plataforma. A associação do Pro entre plataformas é explícita.

## Contratos para a app

| Operação | Argumentos e resultado |
| --- | --- |
| `get_collection` | Conta confirmada. Devolve `{"version":0,"entries":[]}` para uma conta vazia. |
| `sync_collection` | `p_version` e `p_entries`. Cada entrada é JSON com `id` único. Devolve `{applied,version,entries}`. Um conflito devolve o snapshot atual. Um pedido repetido com as mesmas entradas tem sucesso sem aumentar a versão. Enviar coleções até 4 MB de JSON e excluir exemplos. |
| `get_pro` | `p_platform` opcional. Devolve `{"active":true}` para uma compra associada à conta ou uma sessão de compra da plataforma pedida, revalidada dentro de 30 dias. |
| `store-purchase` | POST autenticado `{platform,proof,link}`. `proof` é o JWS StoreKit 2 ou o token Play. `link` requer consentimento expresso do titular e conta confirmada. Devolve `{active:true}` após validação e, no Android, reconhecimento do servidor. O iOS finaliza no cliente após o sucesso. |
| `get_offers` | `p_catalog_id`, `p_volume_ml` opcional e `p_region` com `mainland` por defeito. Lista objetos com `id`, `catalogId`, `volumeMl`, `format`, `merchant`, `priceCents`, `shippingCents`, `totalCents`, `verifiedAt`, `inStock`, `url`, `affiliate`, `currency`, `region` e `alertsAvailable`. Custos e total desconhecidos são nulos. |
| `get_price_history` | `p_offer_id` e `p_platform` opcional. Lista de `verifiedAt`, `priceCents` e `shippingCents`. Aplica direitos Pro e autorização da fonte. |
| `save_price_alert` | `p_rule` com `id` opcional, `catalogId`, `volumeMl`, `format`, `region`, `mode`, `basis`, `targetCents`, `merchant`, `active`, `muted` e `platform`. Os formatos aceites incluem `bottle`, `sample`, `decant`, `refill`, `tester` e `set`. As regiões são `mainland`, `azores` e `madeira`. O modo é `target` ou `drop`. A base é `total` ou `item`. Devolve a mesma regra, com `conditionMet`. Ao repetir uma criação pode enviar o mesmo UUID. |
| `get_price_alerts`, `get_price_events`, `delete_price_alert` | Sessão válida. Devolve regras ou eventos da sessão, ou elimina a regra por `p_id`. Eventos preservam versão, formato, volume e valor no momento observado. Ao abrir um evento, consultar a oferta atual novamente. |
| `set_push_device` | Sessão válida. `p_token` FCM, `p_locale` em `pt-PT` ou `en` e `p_active`. Chamar após autorização do utilizador e quando o token mudar. Retirar o token antes de terminar a sessão. A app pode consultar a caixa de alertas mesmo sem token. |
| `delete-account` | POST autenticado com JSON `{"confirmation":"delete"}`. Devolve `{"deleted":true}`. Elimina o ID da sessão validada. A página web deve enviar ainda `apikey` com a chave pública Supabase e estar em `SC_WEB_ORIGINS`. |

`401 unauthorized` indica sessão inválida. `409 purchase_pending` indica pagamento pendente. `409 purchase_already_linked` preserva o titular anterior. `409 link_required` pede consentimento de associação. `422 purchase_invalid` impede a concessão. `503 acknowledgement_pending` indica uma confirmação do Play pendente. Deve voltar a invocar a validação posteriormente. `alert_limit` indica que o máximo de regras ativas foi atingido.

## Exercitar em isolamento

Na raiz do repositório, com Docker e Node em Windows:

~~~powershell
& supabase/tests/test-postgres.ps1
npx --yes deno test --config supabase/deno.json --allow-env --allow-net=127.0.0.1 supabase/tests/edge_test.ts
$files = Get-ChildItem supabase/functions -Filter index.ts -Recurse | ForEach-Object FullName
npx --yes deno check --config supabase/deno.json $files
~~~

Os testes SQL arrancam um contentor PostgreSQL com Auth mínimo e a rede desativada. As migrações correm de raiz. O teste elimina esse contentor ao terminar. Os preços e compras são um conjunto pequeno e fictício criado dentro da transação do teste. O teste Deno simula o GoTrue em localhost para validar autenticação, confirmação, CORS e chamada de eliminação.

Para uma sessão de desenvolvimento completa com a CLI Supabase, instalar a versão compatível com PostgreSQL 17, correr `supabase start` na raiz e `supabase functions serve --env-file <ficheiro-local>` num segundo terminal. A CLI gera as chaves locais. O `config.toml` ativa signup e confirmação de email. Consultar o ambiente local com `supabase status`. Parar esse projeto quando a sessão terminar. Preparar um ficheiro local a partir do [exemplo de configuração](../../supabase/.env.example). Guardar valores reais no gestor de segredos ou num ficheiro local ignorado.

## Configuração por ambiente

1. Criar os projetos Supabase de teste e produção depois de autorizado. Manter base de dados e segredos separados. Fazer `supabase db push` no ambiente pretendido após uma revisão da ligação e da cópia de segurança. Implantar as seis funções e guardar segredos sem séries de comandos que os imprimam. O Supabase injeta URL e chaves nas funções. Usar só a chave pública no Flutter e no site.
2. Em Auth, ativar confirmação de email e permitir convidados quando necessário. Configurar SMTP e origens com URLs exatas, incluindo o destino da recuperação. Carregar os modelos [confirmação](email/confirm-signup.html) e [recuperação](email/recovery.html). A app passa metadado `locale` e os modelos usam inglês por defeito. Configurar proteção antiabuso e limites de signup tendo em conta convidados. Testar registo, verificação do email, recuperação, saída e eliminação com contas de teste.
3. Configurar `SC_STORE_ENV`, ID do produto, IDs nativos confirmados e `SC_PURCHASE_PROOF_KEY_BASE64` com 32 bytes aleatórios codificados em base64. Proteger a cópia da chave juntamente com o plano de recuperação. A prova de compra usada na reconciliação fica cifrada com AES-GCM. O servidor usa o identificador SHA-256 para comparar compras. Antes de rodar a chave, preparar migração de reencifragem ou manter acesso à chave anterior.
4. Apple. Configurar `SC_APPLE_KEY_ID`, `SC_APPLE_PRIVATE_KEY` e `SC_APPLE_ISSUER_ID` com credenciais In-App Purchase, `SC_APPLE_BUNDLE_ID` e em produção `SC_APPLE_APP_ID`. `SC_APPLE_ROOT_CERTS_BASE64` contém certificados raiz oficiais em DER codificados em base64 e separados por vírgula. Configurar Version 2 Server Notifications em `/functions/v1/apple-store-events`. Confirmar validação do JWS, acesso à App Store Server API e verificações de certificados na runtime Edge. Testar `REFUND`, `REVOKE` e `REFUND_REVERSED`. [API Apple](https://developer.apple.com/documentation/appstoreserverapi) · [Certificados Apple](https://www.apple.com/certificateauthority/)
5. Google. Autorizar a conta de serviço do Play Developer API, configurar `SC_GOOGLE_PLAY_SERVICE_ACCOUNT` e `SC_GOOGLE_PACKAGE_ID`. Configurar RTDN com tópico e subscrição push autenticada apontada a `/functions/v1/google-store-events`, com `SC_GOOGLE_PUBSUB_AUDIENCE`, `SC_GOOGLE_PUBSUB_SENDER` e nome completo da subscrição em `SC_GOOGLE_PUBSUB_SUBSCRIPTION`. Restringir quem pode publicar no tópico e confirmar compra, reconhecimento, cancelamento e reembolso total. [Ciclo de compra única](https://developer.android.com/google/play/billing/lifecycle/one-time) · [RTDN](https://developer.android.com/google/play/billing/rtdn-reference)
6. Configurar Firebase Cloud Messaging HTTP v1 com `SC_FCM_PROJECT_ID` e `SC_FCM_SERVICE_ACCOUNT` de permissões de envio. Configurar APNs no mesmo projeto Firebase para iOS. Testar autorização, renovação de token, entrega e abertura do alerta num equipamento real. A notificação leva uma mensagem genérica e o UUID do evento. [FCM HTTP v1](https://firebase.google.com/docs/cloud-messaging/send/v1-api)
7. Preparar Vault e ativar os cron jobs de [operações](../../supabase/ops/schedule.sql). Criar `scent_functions_url` e `scent_job_secret`, este último com o mesmo valor de `SC_JOB_SECRET`, aleatório e pelo menos 32 caracteres. Assumir lotes iniciais de 12 reconciliações por hora e feeds de quatro em quatro horas, sujeitos a quotas e ao acordo comercial. Os webhooks processam alterações fora desses intervalos. [Funções agendadas no Supabase](https://supabase.com/docs/guides/functions/schedule-functions)

## Adicionar fonte de preços em Portugal

A integração Awin aceita o feed CSV Standard de um anunciante aprovado. Confirma com o parceiro a utilização na app, apresentação de links, histórico e alertas. O acesso ao feed Primor PT está por confirmar. O adaptador para Notino ou CJ depende das especificações e do acesso autorizado. Outro fornecedor pode reutilizar o mesmo importador SQL normalizado. [Lista de feeds Awin](https://help.awin.com/developers/docs/downloading-a-list-of-your-product-feeds) · [Colunas Awin](https://help.awin.com/developers/docs/hosting-feeds)

- Em `scent_private.feeds`, registar identificador, loja, hosts HTTPS exatos e validade em segundos. Preencher `authorized_at` depois da autorização. Ligar `show_history`, `allow_alerts` e `affiliate` quando autorizados. Os hosts autorizados devem coincidir com o link publicado, incluindo o domínio afiliado quando aplicável. A migração cria tabelas vazias.
- Configurar `SC_AWIN_FEED_ID`, `SC_AWIN_FEED_LIST_URL`, `SC_AWIN_ADVERTISER_ID`, `SC_AWIN_SOURCE_ID` e voltar a verificar o fuso de `Last Imported` com `SC_AWIN_SOURCE_TIMEZONE_OFFSET`. Apenas uma correspondência com país PT e adesão ativa é elegível. Confirmar limite inicial para o feed completo de 40 000 linhas e 16 MB descomprimidos. Para volumes superiores dimensionar importação por lotes e rever a completude da fonte.
- Usar o identificador e título do produto em `unmatched_products` para revisão. Inserir em `feed_matches` a versão exata do catálogo, volume, formato e GTIN quando comprovado. A importação deteta GTIN alterado e exige revisão. Uma oferta pode surgir somente na região coberta pelo feed.
- Manter `SC_AWIN_MAINLAND_SHIPPING_VERIFIED=false` até confirmar que os portes se aplicam a um artigo em Portugal continental, sem restrições. Regiões sem cobertura retornam lista vazia. O serviço expira as ofertas a partir da data de origem e só gera alertas com stock e custos necessários conhecidos. Se a autorização terminar, retirar `authorized_at` para parar a exposição e a entrega.
- A avaliação de descida acompanha o melhor preço elegível da mesma variante. É registada uma ocorrência na entrada na condição e o alerta volta a armar quando o preço sobe ou ultrapassa o teto, segundo a regra. O histórico de observações guarda até 90 dias quando autorizado. O cliente deve mostrar a data do preço e consultar a versão atual ao abrir o evento.

## Monitorização e recuperação

- Verificar fila de notificações, falhas de email, códigos Apple e Google, e contagem de compras à espera de reconciliação. As funções registam classes de erro e contagens, sem provas de compra, tokens ou inventários.
- Verificar `last_attempt_at`, `last_outcome`, `last_success_at` e `source_imported_at` dos feeds. Ao retirar a fonte, tornar a configuração inativa e limpar dados conforme a licença. Uma fonte desatualizada deixa de produzir ofertas ou eventos.
- Uma notificação fica elegível para até cinco tentativas e a fila é revista após dois dias. O serviço retira tokens inválidos ou sem renovação há 90 dias. O registo do evento é idempotente. Um timeout após aceitação pelo FCM pode levar a nova entrega do mesmo UUID, que a app deve reconhecer.
- A eliminação da conta apaga snapshot, alertas, eventos, sessões associadas e tokens de push por cascata. A compra da loja fica sem titular interno e pode ser novamente validada e associada a uma conta verificada. O comprovativo cifrado e o identificador técnico permanecem para reconciliação e recuperação. Confirmar janelas de retenção, backups e política de conservação reais com o responsável antes de publicar o aviso de privacidade.
- Se restaurar uma cópia da base de dados, revalidar compras com ambas as lojas, impedir reintrodução de dados eliminados e suspender alertas até revalidar preços. Guardar credenciais e chaves de cifragem no procedimento de recuperação. Evitar ligar um projeto de teste à base de produção.
- Medir pedidos de funções, linhas e volume de dados, periodicidade e custos de SMTP, feeds e Firebase antes de lançamento. A hipótese de 1 000 utilizadores e 5% de conversão a 29,99 € representa 1 499,50 € brutos numa única vez. Com 36 meses de horizonte dá um teto médio bruto de 41,65 € por mês antes de comissões, impostos, reembolsos e suporte. Os preços, volumes e acordos reais estão pendentes.

## Estado

A validação local usa PostgreSQL 17 e Deno. Os contratos SQL cobrem versões, isolamento entre contas, restauro por convidado na loja de origem, associação entre plataformas, revogação, deduplicação de alertas e eliminação. A validação externa precisa de um projeto Supabase, SMTP e URLs reais, acesso às duas lojas da app, credenciais FCM/APNs e um feed comercial aprovado. A configuração de produção, as compras reais de teste e a entrega de notificações em dispositivos aguardam essas credenciais.

Confirmar em App Store Connect o ambiente usado pela equipa de revisão nos testes da compra integrada. A API valida as transações no ambiente configurado. A validação da revisão faz parte da checklist de publicação, com direitos de teste reservados ao ambiente sandbox.

## Orçamento de ensaio a 36 meses

Para planear o ensaio, estes são cenários hipotéticos em euros mensais, sem cotações. As colunas de custos são pressupostos ajustáveis, incluindo alojamento e operações. A hipótese mantém a mesma coorte durante 36 meses e não pressupõe vendas repetidas. O equivalente bruto é utilizadores × conversão × 29,99 € ÷ 36. A comissão da loja, o IVA, os reembolsos, o desenvolvimento e o apoio reduzem a margem.

| Utilizadores | Conversão | Sincronização, BD e email | Feed e ingestão | Alertas e tarefas | Custo mensal | Equivalente bruto mensal |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 000 | 2% | 25 € | 10 € | 5 € | 40 € | 16,66 € |
| 1 000 | 5% | 25 € | 10 € | 5 € | 40 € | 41,65 € |
| 10 000 | 5% | 90 € | 60 € | 30 € | 180 € | 416,53 € |

No cenário intermédio a folga bruta é só 1,65 €/mês antes de deduções. Antes de vender, substituir os pressupostos pelo acordo do feed, custos por região, tamanho e frequência dos documentos transferidos, filas e tentativas por evento. Medir com contas de ensaio, em separado das vendas. Se a carga exceder o previsto, rever primeiro o envio de documentos completos e a frequência dos ciclos de preço.
