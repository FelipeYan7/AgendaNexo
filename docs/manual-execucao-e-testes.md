# AgendaNexo: manual de execução e testes (Windows + Chrome)

Guia para executar e testar o app no dia a dia, depois da instalação descrita no
[README](../README.md#5-instalação-passo-a-passo-windows). Use **somente dados fictícios**: nada de nomes, telefones ou
e-mails reais de pacientes.

- Nos comandos abaixo, `<pasta-do-projeto>` é a pasta onde você clonou o repositório
  (ex.: `C:\projetos\AgendaNexo`).
- O app roda na porta **8765**, que é a origem autorizada no Google. Se outro programa usar essa
  porta, veja o passo 7.

---

## Parte 1: executar o aplicativo

### 1. Abrir o Docker Desktop

O banco de dados local (Supabase) roda no Docker. Abra o **Docker Desktop** pelo menu Iniciar e
espere aparecer "Engine running" no canto inferior esquerdo.

### 2. Abrir o terminal

Abra o **Windows PowerShell**: menu Iniciar, digite `PowerShell` e tecle Enter.
O Terminal do Windows também serve, desde que a aba seja PowerShell.

### 3. Entrar na pasta do projeto

```powershell
cd "<pasta-do-projeto>"
```

### 4. Verificar o ambiente

```powershell
flutter --version
```
Esperado: Flutter 3.50 ou mais novo (Dart 3.14 ou mais novo).

```powershell
flutter devices
```
Esperado: uma linha com `Chrome (web)`. Não é preciso ter Android configurado para rodar no
navegador (para o Android, veja a seção 7 do README). No `flutter doctor -v`, o aviso de
"Visual Studio" só afeta apps de Windows e pode ser ignorado.

### 5. Iniciar o banco de dados local

```powershell
npx supabase start
```
Na primeira vez pode demorar alguns minutos (baixa as imagens do Docker). Ao final, confira:

```powershell
npx supabase status
```
Esperado: `API URL: http://127.0.0.1:54321` e `Mailpit URL: http://127.0.0.1:54324`.

> **Atenção:** não rode `npx supabase db reset` sem querer: ele **apaga todos os dados locais**
> (contas e pacientes de teste). Para aplicar migrations novas sem apagar nada, use
> `npx supabase migration up`.

### 6. Instalar/atualizar as dependências do Flutter

```powershell
flutter pub get
```
Só é necessário na primeira vez ou depois de mudanças no `pubspec.yaml`, mas rodar de novo não faz mal.

### 7. Verificar se a porta 8765 está livre

```powershell
Get-NetTCPConnection -LocalPort 8765 -State Listen -ErrorAction SilentlyContinue
```
- **Nada aparece:** a porta está livre. Siga para o passo 8.
- **Aparece uma linha:** outro programa está usando a porta. Descubra qual é:
  ```powershell
  Get-Process -Id (Get-NetTCPConnection -LocalPort 8765 -State Listen).OwningProcess
  ```
  Se for um `dart` ou `flutter` de uma execução anterior, feche aquele terminal. O Google Agenda só
  aceita a origem `http://localhost:8765`. Se precisar usar outra porta, cadastre a nova origem no
  Google Cloud (Google Auth Platform → Clientes → seu cliente Web → Origens JavaScript autorizadas).

### 8. Executar o app no Chrome

```powershell
flutter run -d chrome --web-port 8765 --dart-define-from-file=env/web.json
```
A primeira compilação leva cerca de 30 segundos. Uma janela do Chrome abre sozinha com o app.
O terminal fica "preso" mostrando os comandos do Flutter: isso é normal, não feche.

O arquivo `env/web.json` (fora do git) tem a URL do banco local, a chave pública e o Client ID do
Google. Se ele não existir, copie `env/exemplo.json` para `env/web.json` e preencha.

### 9. Acessar o aplicativo

A janela aberta pelo Flutter já mostra o app. Também é possível abrir **http://localhost:8765** em
qualquer janela do Chrome.

### 10. Verificar se está funcionando

1. A tela **"Bem-vindo(a) de volta"** aparece (login).
2. Entre com a conta de demonstração `demo@exemplo.test` (senha no README, seção 5.6), que já tem
   pacientes, agenda, feriados e bloqueios fictícios, ou crie uma conta fictícia (item A1).
3. O código de confirmação **não vai para um e-mail real**: abra **http://127.0.0.1:54324**
   (Mailpit), que guarda os e-mails enviados pelo Supabase local.

### 11. Encerrar

- **App:** no terminal do Flutter, tecle `q`, ou use `Ctrl+C` e confirme com `S`.
- **Banco local** (opcional, libera memória; os dados são mantidos):
  ```powershell
  npx supabase stop
  ```
- Se quiser, feche o Docker Desktop depois.

### 12. Executar de novo em outro momento

1. Abra o Docker Desktop e espere "Engine running".
2. No PowerShell:
   ```powershell
   cd "<pasta-do-projeto>"
   ```
   ```powershell
   npx supabase start
   ```
   ```powershell
   flutter run -d chrome --web-port 8765 --dart-define-from-file=env/web.json
   ```

**Durante o desenvolvimento**, com o app rodando, tecle no terminal do Flutter:
- `r`: aplica alterações de código mantendo o estado (hot reload);
- `R`: reinicia o app (hot restart).

---

## Parte 2: verificações automáticas

Execute na pasta do projeto, com o Docker e o Supabase local ligados.

```powershell
dart format lib test
```
Padroniza a formatação. Esperado: `Formatted N files (0 changed)` quando já está tudo formatado.

```powershell
flutter analyze
```
Esperado: `No issues found!`

```powershell
flutter test
```
Esperado: `All tests passed!`. O contador "~51" são os testes de integração, pulados nesta forma.

Testes de integração **reais** contra o banco local (criam usuários fictícios):
```powershell
$env:SUPABASE_TESTE_URL='http://127.0.0.1:54321'; $env:MAILPIT_TESTE_URL='http://127.0.0.1:54324'; $env:SUPABASE_TESTE_KEY=(npx supabase status -o json | ConvertFrom-Json).PUBLISHABLE_KEY; flutter test test/integracao
```
Esperado: `All tests passed!`

Regras e segurança do banco (RLS, isolamento entre psicólogos, RN01–RN03):
```powershell
npx supabase test db
```
Esperado: `Result: PASS`

Compilação web de produção:
```powershell
flutter build web --release --dart-define-from-file=env/web.json
```
Esperado: `√ Built build\web`. Um aviso sobre "Wasm dry run" é só informativo.

---

## Parte 3: checklist de validação manual no navegador

Legenda de dependências: **[BD]** Supabase local (Docker) · **[E-mail]** Mailpit ·
**[Google]** Google Calendar API, internet e sua conta Google de teste.

### A. Autenticação [BD]

| # | Teste | Resultado esperado |
|---|---|---|
| A1 | Na tela de login, toque em **Criar conta**. Preencha nome `Psicóloga Teste Dois`, e-mail `teste.dois@exemplo.test`, uma senha com 8+ caracteres, letras e números, e a confirmação. Toque em **Criar conta**. | Vai para "Confirme seu e-mail". |
| A2 | **[E-mail]** Abra http://127.0.0.1:54324, abra o e-mail "seu código de confirmação" e digite o código de 6 dígitos no app. | Entra na tela inicial: "Olá, Psicóloga". |
| A3 | Na tela de cadastro, tente uma senha `abc` ou uma confirmação diferente. | Mensagens de validação aparecem e nada é enviado. |
| A4 | Toque no ícone de sair (canto superior direito) → **Sair**. | Pede confirmação e volta ao login. |
| A5 | Entre com uma senha errada. | "E-mail ou senha incorretos." |
| A6 | Entre com a senha correta e recarregue a página (F5). | Continua logado (sessão mantida). |
| A7 | **[E-mail]** No login, use **Esqueci minha senha**, informe o e-mail, digite o código recebido no Mailpit e defina uma senha nova. | Entra no app; a senha antiga deixa de funcionar. |

### B. Pacientes [BD]

| # | Teste | Resultado esperado |
|---|---|---|
| B1 | Início → **Pacientes** (conta nova). | "Nenhum paciente cadastrado" com botão de cadastrar. |
| B2 | **Novo paciente** → toque em **Cadastrar** com tudo vazio. | "Informe o nome." e "Informe o telefone." |
| B3 | Nome `Ana Fictícia`, telefone `11988887777`, e-mail `ana@exemplo.test` → **Cadastrar**. | Volta à lista; telefone exibido como `(11) 98888-7777`. |
| B4 | Cadastre `Bruno Exemplo` com telefone `1133334444`, sem e-mail. | Aceito (e-mail é opcional); exibido `(11) 3333-4444`. |
| B5 | Tente um telefone com 9 dígitos ou o e-mail `ana@`. | Mensagem de validação; não salva. |
| B6 | Na busca, digite `ana`, depois `exemplo.test`, depois `3333`. | Filtra por nome (sem acento), por e-mail e por telefone. |
| B7 | Abra a Ana, mude o nome e toque em **Salvar alterações**. | "Paciente atualizado." e o nome muda na lista. |
| B8 | Abra o Bruno → menu ⋮ → **Desativar** → confirme. | Some da lista; aparece o filtro "Mostrar inativos (1)". Ao marcar o filtro, ele volta com a etiqueta "Inativo". |
| B9 | Abra um paciente **sem** agendamentos → ⋮ → **Excluir** → confirme. | "Paciente excluído." |
| B10 | Um paciente **com** agendamento (veja C3) → ⋮ → **Excluir**. | Recusado: "possui agendamentos… Desative-o". |

### C. Agendamentos e agenda [BD]

| # | Teste | Resultado esperado |
|---|---|---|
| C1 | Início → **Cadastrar agendamento** → toque em **Agendar** vazio. | "Escolha o paciente." Ao escolher o paciente, a mensagem some. |
| C2 | Escolha a data de hoje e um horário que **já passou**. | "Escolha uma data e um horário futuros." (RN02). Dias passados aparecem desabilitados no calendário. |
| C3 | Paciente Ana, amanhã às 14:00, 50 min → **Agendar**. | "Agendamento criado." O texto "Das 14:00 – 14:50" aparece antes de salvar. |
| C4 | Pela **agenda**, toque no dia de amanhã → **Novo agendamento** → outro paciente às **14:30**. | Recusado: "Já existe um atendimento nesse horário" (RN03). Às 14:50 é aceito (horário encostado). |
| C5 | Início → **Ver agenda**. | Calendário em português, com marcador no dia; ao tocar no dia, a lista aparece em ordem de horário. |
| C6 | Toque no atendimento → mude o horário → **Salvar alterações**. | Mesma tela em modo de edição (RF10); a agenda mostra o novo horário. |
| C7 | Edite o atendimento e mude a **Situação** para "Cancelado". | Na agenda, o nome aparece riscado com a etiqueta "Cancelado"; o horário fica livre para outro agendamento. |
| C8 | Na agenda, ⋮ → **Excluir** → **Cancelar**; depois ⋮ → **Excluir** → **Excluir**. | O primeiro não exclui nada; o segundo mostra "Agendamento excluído." (RF12). |

### D. Google Agenda [BD] [Google]

Pré-requisito: a sua conta Google deve estar em **Usuários de teste** no Google Cloud (Público-alvo).

| # | Teste | Resultado esperado |
|---|---|---|
| D1 | Início → ⚙ **Configurações** → **Conectar Google Agenda** → escolha a conta → se aparecer "O Google não verificou este app", **Continuar** → autorize. | "Conectado ao calendário 'Atendimentos'" e "Tudo sincronizado." |
| D2 | Abra https://calendar.google.com → calendário **Atendimentos**. | Os atendimentos futuros aparecem como "Atendimento", **sem** nome, telefone ou e-mail do paciente. |
| D3 | No app, mude o horário de um atendimento. | No Google, o **mesmo** evento muda de horário (não duplica). |
| D4 | Recarregue a página (F5) e abra a agenda. | Aviso "Autorize o Google Agenda…" ou "N atendimento(s) aguardando envio" com o botão **Sincronizar**. Toque nele: o ícone do item fica verde. |
| D5 | Exclua um atendimento já enviado. | Some da agenda do app e do Google Agenda. |
| D6 | Configurações → **Desconectar** → confirme. | "Não conectado". Novos atendimentos não vão mais ao Google; os eventos já enviados continuam lá. |

Se o popup do Google não abrir, permita pop-ups para `localhost:8765` no Chrome
(ícone na barra de endereço) e tente de novo.

### F. Configuração da agenda [BD]

| # | Teste | Resultado esperado |
|---|---|---|
| F1 | ⚙ Configurações → **Agenda**. | Jornada padrão: segunda a sexta, 08:00–12:00 e 13:00–18:00 ("Total: 45 h por semana"); sábado e domingo "Sem atendimento". |
| F2 | Ligue o **sábado**, ajuste um intervalo e toque em **Salvar configuração**. Volte e abra de novo. | "Configuração da agenda salva." A configuração continua lá. |
| F3 | Mude os limites das cores de ocupação e salve. Abra a agenda. | As cores dos dias mudam conforme os novos limites. |

### G. Feriados [BD]

| # | Teste | Resultado esperado |
|---|---|---|
| G1 | ⚙ Configurações → **Feriados**. | Lista dos feriados nacionais do ano (inclui Carnaval e Corpus Christi como ponto facultativo). As setas trocam o ano. |
| G2 | **Novo feriado** municipal anual (ex.: dia 25 de janeiro) → Salvar. Tente cadastrar outro no mesmo dia. | O primeiro aparece na lista; o segundo é recusado ("Já existe um feriado cadastrado nesse dia."). |
| G3 | Na agenda, toque num feriado. Depois, **Novo agendamento** nesse dia. | O nome do feriado aparece no dia e o formulário avisa, **sem impedir** o agendamento. |

### H. Bloqueios [BD]

| # | Teste | Resultado esperado |
|---|---|---|
| H1 | ⚙ Configurações → **Bloqueios** → **Novo bloqueio** de dia inteiro num dia com atendimentos. | O formulário lista os atendimentos já marcados; ao salvar, avisa que foram **mantidos**. |
| H2 | Na agenda, o dia bloqueado. | Fundo cinza; ao tocar, "Bloqueado · dia inteiro · ...". Bloqueio de algumas horas aparece com contorno. |
| H3 | Tente marcar um atendimento dentro do bloqueio. | Recusado: "Esse horário está bloqueado na agenda...". |
| H4 | Exclua o bloqueio (com confirmação). | O dia volta a aceitar atendimentos. |

### I. Ocupação e indicadores [BD]

| # | Teste | Resultado esperado |
|---|---|---|
| I1 | Na agenda (conta de demonstração), observe as barrinhas sob os dias e a legenda. | Cores de ocupação baixa, moderada, alta e lotada; o dia selecionado mostra "Ocupação X% · Faixa (h de h)". |
| I2 | Início → **Indicadores**; use as setas para trocar de mês. | Números do mês (atendimentos, comparecimento, cancelamentos, ocupação...) e gráficos; tocar numa barra mostra o valor; "Ver em tabela" lista os dados. |
| I3 | Abra um mês sem atendimentos. | "Nenhum atendimento neste mês.", sem gráficos vazios. |

### J. Telas pequenas e erros de conexão [BD]

| # | Teste | Resultado esperado |
|---|---|---|
| J1 | No Chrome, F12 → ícone de celular (Toggle device toolbar) → escolha um celular. Navegue por agenda, indicadores e configurações. | Tudo cabe na tela, sem textos cortados; indicadores em duas colunas. |
| J2 | Com o app aberto, rode `npx supabase stop` e troque de tela. Depois `npx supabase start` e toque em **Tentar novamente**. | Mensagem de falta de conexão com "Tentar novamente"; depois os dados voltam. |

### E. Segurança e isolamento [BD]

| # | Teste | Resultado esperado |
|---|---|---|
| E1 | Com a conta A, cadastre um paciente. Saia, entre com a conta B (crie outra conta fictícia). | A conta B **não** vê pacientes nem agendamentos da A. |
| E2 | Saia da conta e, no Chrome, abra o DevTools (F12) → Application → Local Storage → `http://localhost:8765`. | Não existe mais a chave `...agendanexo.sessao`. |

---

## Problemas comuns

| Sintoma | Solução |
|---|---|
| `flutter` não é reconhecido | Feche e abra o PowerShell de novo (o PATH é lido ao abrir). |
| "Sem conexão com o servidor" no app | O Docker Desktop ou o Supabase local está parado: rode `npx supabase start`. |
| Porta 8765 ocupada | Passo 7 da Parte 1. |
| Popup do Google bloqueado | Permita pop-ups para `localhost:8765` no Chrome. |
| Erro `origin_mismatch` no Google | A origem `http://localhost:8765` não está cadastrada no cliente OAuth Web. |
| Erro `access_denied` no Google | A conta não está em "Usuários de teste" no Google Cloud. |
