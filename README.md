# AgendaNexo

**Agenda de atendimentos para psicólogos(as).** Aplicativo Flutter para organizar pacientes e
sessões: agenda com calendário, regras contra conflitos de horário, feriados, bloqueios,
indicadores de ocupação e sincronização opcional com o Google Agenda. Roda no **navegador
(Chrome)** e no **Android**, com o mesmo código.

> Projeto acadêmico da disciplina **Programação para Dispositivos Móveis** da **USCS**
> (Universidade Municipal de São Caetano do Sul), sob orientação do Prof. Me. Raphael Lopes de Souza.

---

## Sumário

1. [O que é o AgendaNexo](#1-o-que-é-o-agendanexo)
2. [Funcionalidades](#2-funcionalidades)
3. [Tecnologias](#3-tecnologias)
4. [Organização do projeto](#4-organização-do-projeto)
5. [Instalação passo a passo (Windows)](#5-instalação-passo-a-passo-windows)
6. [Executar no navegador (Chrome)](#6-executar-no-navegador-chrome)
7. [Executar no Android](#7-executar-no-android)
8. [Testes](#8-testes)
9. [Configurações e serviços externos](#9-configurações-e-serviços-externos)
10. [Problemas comuns e soluções](#10-problemas-comuns-e-soluções)
11. [Estado do projeto e limitações](#11-estado-do-projeto-e-limitações)
12. [Segurança e privacidade](#12-segurança-e-privacidade)
13. [Equipe](#13-equipe)

---

## 1. O que é o AgendaNexo

Muitos psicólogos(as) autônomos controlam a agenda em papel, planilhas ou aplicativos de
mensagem. Isso causa horários duplicados, esquecimentos e pouca visão de quanto a agenda está
ocupada.

O AgendaNexo reúne em um só lugar:

- o **cadastro dos pacientes** (somente dados de contato, **nada clínico**);
- a **agenda de atendimentos**, com calendário mensal e semanal, e regras que impedem horário
  no passado e atendimentos sobrepostos;
- a **jornada de trabalho**, os **feriados** e os **bloqueios** (férias, congressos), com a
  **ocupação** de cada dia em cores;
- **indicadores** do mês (comparecimento, cancelamentos, ocupação, horários mais procurados);
- a **cópia dos horários no Google Agenda** (opcional), sem expor dados dos pacientes.

Cada psicólogo enxerga **somente os próprios dados**. Isso é garantido pelo próprio banco de
dados (Row Level Security), e não apenas pelo aplicativo.

## 2. Funcionalidades

| Área | O que o usuário pode fazer |
|---|---|
| **Conta** | Criar conta, confirmar o e-mail por código de 6 dígitos, entrar, sair, recuperar a senha por código. A sessão continua ativa ao fechar e abrir o app. |
| **Pacientes** | Cadastrar, editar, buscar (por nome sem diferenciar acentos, por telefone ou e-mail), desativar e reativar. Paciente com atendimentos não pode ser excluído, só desativado. |
| **Agendamentos** | Criar e editar na mesma tela; escolher ou cadastrar o paciente; data, horário e duração (padrão 50 min); situação *agendado*, *realizado*, *cancelado* ou *falta*. |
| **Regras** | Não permite horário no passado, atendimentos sobrepostos nem horário dentro de um bloqueio. As regras valem no app **e** no banco. |
| **Agenda** | Calendário em português (mês ou semana): fins de semana destacados, feriados com contorno, bloqueios em cinza e uma barrinha colorida com a **ocupação** do dia; lista do dia com editar e excluir. |
| **Configurações → Agenda** | Horários de atendimento por dia da semana (vários intervalos por dia), limites das cores de ocupação, estado/município e se feriados contam como dia sem atendimento. |
| **Configurações → Feriados** | Feriados nacionais calculados automaticamente (inclusive Carnaval, Páscoa e Corpus Christi) e cadastro de feriados estaduais, municipais e folgas pessoais. |
| **Configurações → Bloqueios** | Bloquear dias inteiros ou algumas horas. Atendimentos já marcados no período são avisados e **nunca** cancelados automaticamente. |
| **Indicadores (BI)** | Por mês: atendimentos, realizados e horas, comparecimento, cancelamentos, ocupação, pacientes atendidos e novos, horário mais procurado; gráficos de ocupação por dia, situação, dia da semana e horário, com tabela. Só números agregados, sem dados de pacientes. |
| **Google Agenda** *(opcional)* | Conectar a conta Google e copiar os atendimentos para um calendário próprio "Atendimentos", com o título genérico "Atendimento". |

**Requisitos da disciplina:** RF01–RF12 (inclusive o RF03, indicadores), RN01–RN03 e RNF01–RNF03
estão implementados. Adaptações em relação ao relatório inicial: API do **Supabase** (e não JSON
Server), pacientes como cadastro próprio e horário com início e fim (RN03 ampliada para "nenhuma
sobreposição").

## 3. Tecnologias

| Tecnologia | Para que é usada |
|---|---|
| [Flutter](https://flutter.dev) 3.50 / Dart 3.14 | Aplicativo (Web e Android, mesmo código) |
| [`material_ui`](https://pub.dev/packages/material_ui) | Componentes visuais Material 3, paleta fria |
| [Supabase](https://supabase.com) (PostgreSQL, Auth, API REST) | Banco de dados, contas e API |
| Row Level Security, triggers e constraints | Isolamento por usuário e regras de negócio no banco |
| pgTAP | Testes automatizados do banco |
| Docker + Supabase CLI (via `npx`) | Supabase local para desenvolvimento e testes |
| `provider`, `go_router` | Estado das telas e navegação |
| `table_calendar`, `fl_chart`, `intl` | Calendário, gráficos e datas em português |
| `flutter_secure_storage` | Sessão guardada cifrada no aparelho |
| Google Calendar API v3 + OAuth 2.0 | Sincronização opcional com o Google Agenda |
| Mailpit (incluso no Supabase local) | Recebe os e-mails de teste (códigos), sem enviar nada de verdade |

## 4. Organização do projeto

```
AgendaNexo/
├── lib/                      # Código do aplicativo (o mesmo para Web e Android)
│   ├── main.dart             # Ponto de entrada
│   ├── aplicativo/           # Montagem das dependências, rotas e navegação
│   ├── configuracao/         # Leitura e validação da configuração (env/*.json)
│   ├── nucleo/               # Validações, formatação, resultado de operações e tema visual
│   ├── dominio/              # Modelos (paciente, agendamento, bloqueio...) e regras puras
│   │                         #   (feriados, ocupação, indicadores)
│   ├── dados/                # Serviços (Supabase, Google) e repositórios
│   └── apresentacao/         # Telas e controladores, por funcionalidade
├── test/                     # Testes automatizados (espelham lib/)
│   ├── falsos/               # Implementações em memória usadas nos testes
│   └── integracao/           # Testes contra um Supabase local real
├── supabase/
│   ├── migrations/           # Tabelas, regras e permissões (SQL versionado)
│   ├── tests/                # Testes do banco (pgTAP)
│   ├── templates/            # E-mails de confirmação e recuperação de senha
│   ├── seed.sql              # Dados de DEMONSTRAÇÃO (fictícios) do Supabase local
│   └── config.jsonc          # Configuração do Supabase local
├── env/                      # Modelos de configuração (os seus arquivos reais não vão para o Git)
├── android/  web/            # Projetos Android e Web gerados pelo Flutter
└── docs/                     # Guia de instalação, roteiro de teste Android e checklist manual
```

**Arquitetura em camadas:** cada tela (`apresentacao/`) conversa com um **controlador**, que usa
um **repositório** (`dados/repositorios/`), que usa os **serviços** de acesso ao Supabase e ao
Google. As regras de negócio ficam no domínio e no banco. Os testes trocam o banco por versões em
memória.

---

## 5. Instalação passo a passo (Windows)

> Pensado para quem **nunca usou** Flutter, Supabase ou Git. Leva de **40 a 90 minutos** na
> primeira vez, quase tudo em downloads. Os comandos são digitados no **PowerShell**: menu
> Iniciar → digite `PowerShell` → Enter. Para colar um comando no PowerShell, clique com o botão
> direito do mouse na janela.
>
> **macOS e Linux:** os passos são os mesmos, usando o **Terminal**. Diferenças aparecem em
> notas como esta.
>
> Prefere uma versão resumida, só com o caminho principal até o app no Chrome e no celular? Veja o
> [guia de instalação](docs/guia-de-instalacao.md).

### 5.1 Instalar os programas

Instale, nesta ordem. **Depois de cada instalação, feche o PowerShell e abra de novo.**

| # | Programa | Onde baixar | Observação |
|---|---|---|---|
| 1 | **Git** | [git-scm.com/downloads](https://git-scm.com/downloads) | Pode aceitar todas as opções padrão do instalador. |
| 2 | **Google Chrome** | [google.com/chrome](https://www.google.com/chrome/) | |
| 3 | **Node.js (LTS)** | [nodejs.org](https://nodejs.org) | Usado para rodar a ferramenta do Supabase. |
| 4 | **Docker Desktop** | [docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop/) | Aceite ativar o **WSL 2** se pedir e reinicie o computador. No Linux, instale o Docker Engine. |
| 5 | **Flutter** | [docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install) | Versão **3.50 ou mais nova**. Veja o passo a passo abaixo. |

**Flutter no Windows:**

1. Na página do Flutter, escolha **Windows → Web** e baixe o arquivo `.zip` do Flutter.
2. Crie a pasta `C:\dev` e extraia o zip lá dentro, ficando `C:\dev\flutter`. Evite pastas com
   espaço, acento ou sincronizadas pelo OneDrive.
3. Adicione o Flutter ao **Path**: menu Iniciar → digite *"variáveis de ambiente"* → **Editar as
   variáveis de ambiente para sua conta** → selecione **Path** → **Editar** → **Novo** → digite
   `C:\dev\flutter\bin` → **OK** em todas as janelas.
4. Abra um **novo** PowerShell e confira (a resposta deve mostrar `Flutter 3.50` ou mais):

```powershell
flutter --version
```

**Como saber se deu certo:** cada comando abaixo deve responder com um número de versão (se
aparecer "não é reconhecido", veja a [seção 10](#10-problemas-comuns-e-soluções)):

```powershell
git --version
```
```powershell
node --version
```
```powershell
docker --version
```

### 5.2 Baixar o projeto

Escolha uma pasta **fora do OneDrive**, por exemplo `C:\projetos`:

```powershell
mkdir C:\projetos -Force; cd C:\projetos
```
```powershell
git clone https://github.com/FelipeYan7/AgendaNexo.git
```
```powershell
cd AgendaNexo
```

> **Importante:** todos os comandos daqui para frente são executados **dentro da pasta
> `AgendaNexo`**. Se fechar o PowerShell, abra de novo e rode `cd C:\projetos\AgendaNexo`.

### 5.3 Instalar as dependências do Flutter

```powershell
flutter pub get
```

Deve terminar com `Got dependencies!`. Confira se o Chrome é reconhecido (deve aparecer uma linha
`Chrome (web)`):

```powershell
flutter devices
```

### 5.4 Iniciar o Supabase local (banco de dados)

1. Abra o **Docker Desktop** e espere aparecer **"Engine running"** no canto inferior esquerdo.
2. No PowerShell, na pasta do projeto:

```powershell
npx supabase start
```

- Se aparecer `Ok to proceed? (y)`, digite `y` e Enter.
- **Na primeira vez demora** (de 5 a 20 minutos): ele baixa as imagens do Docker (alguns GB).
- **Como saber se deu certo:** no final aparece `Started supabase local development setup` e uma
  lista de endereços, entre eles `API URL: http://127.0.0.1:54321`.

Nessa primeira inicialização, o banco é criado com todas as tabelas e regras e recebe os **dados
de demonstração** (veja a seção 5.6).

| Serviço local | Endereço |
|---|---|
| API do Supabase | http://127.0.0.1:54321 |
| Supabase Studio (ver as tabelas) | http://127.0.0.1:54323 |
| Mailpit (e-mails de teste) | http://127.0.0.1:54324 |

### 5.5 Criar a configuração do aplicativo (`env/web.json`)

O app precisa do endereço do banco e da **chave pública** do Supabase local. Esse arquivo **não vai
para o Git**: cada pessoa cria o seu. Copie e cole o comando inteiro (é uma linha só):

```powershell
$s = npx supabase status -o json | ConvertFrom-Json; [IO.File]::WriteAllText("$PWD\env\web.json", ([ordered]@{ SUPABASE_URL = 'http://127.0.0.1:54321'; SUPABASE_PUBLISHABLE_KEY = $s.PUBLISHABLE_KEY; GOOGLE_WEB_CLIENT_ID = '' } | ConvertTo-Json))
```

Confira (a chave deve começar com `sb_publishable_`):

```powershell
Get-Content env\web.json
```

> **macOS / Linux:**
> ```bash
> CHAVE=$(npx supabase status -o env | grep '^PUBLISHABLE_KEY=' | cut -d'"' -f2)
> printf '{\n  "SUPABASE_URL": "http://127.0.0.1:54321",\n  "SUPABASE_PUBLISHABLE_KEY": "%s",\n  "GOOGLE_WEB_CLIENT_ID": ""\n}\n' "$CHAVE" > env/web.json
> ```

`GOOGLE_WEB_CLIENT_ID` vazio é normal: tudo funciona, exceto o Google Agenda (opcional, seção 9.3).

### 5.6 Dados de demonstração

O arquivo [`supabase/seed.sql`](supabase/seed.sql) cria, **só no Supabase local**, uma conta de
demonstração com dados 100% fictícios:

| | |
|---|---|
| **E-mail** | `demo@exemplo.test` |
| **Senha** | `Demo2026` (existe apenas no seu Supabase local) |
| **Conteúdo** | 16 pacientes fictícios (2 inativos), cerca de 480 atendimentos de 2 meses atrás até o fim do próximo mês (realizados, faltas, cancelados e agendados, com durações de 30 a 90 min e dias de ocupação baixa, moderada, alta e lotada), 2 feriados personalizados e 2 bloqueios. |

As datas são relativas ao dia em que o banco foi criado. Para **recriar** o banco do zero com os
dados de demonstração atualizados:

```powershell
npx supabase db reset
```

> ⚠️ `db reset` **apaga tudo** o que existe no seu Supabase local (contas e dados que você criou)
> e recria o banco. Use só em ambiente de teste. Por segurança, o seed se recusa a rodar se
> encontrar contas que não sejam `@exemplo.test`.

---

## 6. Executar no navegador (Chrome)

Com o Docker Desktop aberto e o Supabase local iniciado (seção 5.4), na pasta do projeto:

```powershell
flutter run -d chrome --web-port 8765 --dart-define-from-file=env/web.json
```

- A primeira compilação leva cerca de 1 minuto. O Chrome abre sozinho em **http://localhost:8765**.
- **Não feche o PowerShell** enquanto usa o app (`q` encerra; `R` reinicia).
- Entre com a conta de demonstração (seção 5.6) **ou** crie uma conta em **Criar conta** com um
  e-mail fictício (ex.: `teste@exemplo.test`). O **código de confirmação** chega no **Mailpit**:
  abra http://127.0.0.1:54324, clique no e-mail e digite o código no app.

> A porta **8765** é a cadastrada no Google para a integração opcional. Se ela estiver ocupada,
> veja a seção 10.

**Para encerrar:** tecle `q` no PowerShell do Flutter. Opcionalmente, pare o Supabase (os dados
são mantidos):

```powershell
npx supabase stop
```

**Em outro dia:** abra o Docker Desktop, entre na pasta do projeto, rode `npx supabase start` e
depois o `flutter run` acima.

---

## 7. Executar no Android

O Android usa **o mesmo código** do navegador. Ele exige ferramentas extras: um **JDK** e o
**Android SDK** (cerca de 2 GB de download). Não é preciso instalar o Android Studio nem
emuladores.

### 7.1 Instalar o JDK e o Android SDK (Windows)

1. **JDK 21:** baixe o instalador **.msi** do *Temurin 21 (LTS)* em
   [adoptium.net](https://adoptium.net/temurin/releases/?version=21&os=windows) e, na instalação,
   marque **"Set JAVA_HOME variable"**. Abra um novo PowerShell e confira com `java -version`.
2. **Android SDK (só as ferramentas de linha de comando):** em
   [developer.android.com/studio](https://developer.android.com/studio#command-line-tools-only),
   seção *"Command line tools only"*, baixe o pacote **Windows**. Extraia o zip e coloque a pasta
   `cmdline-tools` de modo que fique assim:
   `C:\Users\<seu usuário>\AppData\Local\Android\Sdk\cmdline-tools\latest\bin\android.exe`
3. Instale os componentes (baixa cerca de 1 GB e demora; se perguntar sobre licenças, responda
   `y`). Use exatamente os nomes com `/`:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin\android.exe" --no-metrics sdk install platform-tools platforms/android-36 build-tools/36.1.0 ndk/28.2.13676358
```

4. Mostre ao Flutter onde está o SDK, aceite as licenças (responda `y` a todas) e confira:

```powershell
flutter config --android-sdk "$env:LOCALAPPDATA\Android\Sdk"
```
```powershell
flutter doctor --android-licenses
```
```powershell
flutter doctor -v
```

**Como saber se deu certo:** no `flutter doctor -v`, a linha **Android toolchain** aparece com ✓.

> **macOS / Linux:** instale um JDK 21 (ex.: `brew install --cask temurin@21` ou o pacote
> `openjdk-21-jdk`), baixe as *command line tools* do seu sistema, extraia em
> `~/Library/Android/sdk/cmdline-tools/latest` (macOS) ou `~/Android/Sdk/cmdline-tools/latest`
> (Linux) e rode os mesmos comandos trocando o caminho do SDK.

### 7.2 APK de teste para celular físico

O celular precisa acessar o **Supabase local de um computador na mesma rede Wi-Fi**. Para isso
existe um **APK de teste**: na primeira abertura ele pede o **endereço do computador** (ex.:
`192.168.0.15`). O endereço fica salvo no celular e pode ser trocado pelo link **"Trocar
servidor"** na tela de login.

**Gerar o APK de teste** (na pasta do projeto, com o Supabase local rodando):

```powershell
$s = npx supabase status -o json | ConvertFrom-Json; [IO.File]::WriteAllText("$PWD\env\android-teste.json", ([ordered]@{ SERVIDOR_CONFIGURAVEL = $true; SUPABASE_URL = ''; SUPABASE_PUBLISHABLE_KEY = $s.PUBLISHABLE_KEY; GOOGLE_WEB_CLIENT_ID = '' } | ConvertTo-Json))
```
```powershell
flutter build apk --debug --target-platform android-arm64 --dart-define-from-file=env/android-teste.json
```

O arquivo fica em `build\app\outputs\flutter-apk\app-debug.apk` (na primeira vez a compilação
baixa o Gradle e bibliotecas e pode levar 10 minutos ou mais).

**Preparar o computador que roda o Supabase:**

1. Descubra o endereço do computador: rode `ipconfig` e anote o **Endereço IPv4** do adaptador
   **Wi-Fi** (ex.: `192.168.0.15`).
2. Libere a porta 54321 no firewall, **só para redes privadas**, num PowerShell **aberto como
   administrador**:

```powershell
New-NetFirewallRule -DisplayName "AgendaNexo Supabase local (teste)" -Direction Inbound -Protocol TCP -LocalPort 54321 -Action Allow -Profile Private
```

3. Garanta que o Wi-Fi do Windows esteja como **rede privada** (Configurações → Rede e Internet →
   Wi-Fi → propriedades da rede → *Privada*).

**Instalar e testar no celular:** siga o
[roteiro de teste Android](docs/roteiro-teste-android.md) (instalação, primeira abertura,
24 verificações e ficha de resultado). Para remover a regra do firewall depois:

```powershell
Remove-NetFirewallRule -DisplayName "AgendaNexo Supabase local (teste)"
```

> **Por que um APK "debug"?** Só a versão de teste aceita servidor sem HTTPS na rede local (o
> Supabase local não usa HTTPS). A versão de **release** continua exigindo HTTPS e é a indicada
> para um Supabase na nuvem (seção 9.2). O APK de teste é maior e um pouco mais lento, o que é
> normal.

### 7.3 Versão de release (para quando houver Supabase na nuvem)

```powershell
flutter build apk --release --dart-define-from-file=env/producao.json
```

O `env/producao.json` (que você cria, a partir de [`env/exemplo.json`](env/exemplo.json)) deve
apontar para um Supabase **com HTTPS**. Hoje o build de release é assinado com a **chave de debug**,
o que serve para testes, mas **não** para publicar na Play Store: para isso é preciso criar uma
chave de assinatura própria (keystore), que **nunca** deve ir para o repositório.

---

## 8. Testes

Na pasta do projeto:

```powershell
flutter analyze
```
```powershell
flutter test
```

- `flutter analyze` deve terminar com `No issues found!`.
- `flutter test` roda os testes de unidade e de tela (regras, controladores e fluxos completos com
  dados em memória). Os testes de integração aparecem como pulados (`~`) porque precisam do
  Supabase local.

**Testes do banco** (segurança RLS, isolamento entre usuários e regras, com pgTAP):

```powershell
npx supabase test db
```

**Testes de integração** contra o Supabase local real (criam contas fictícias `@exemplo.test` e leem
os códigos no Mailpit):

```powershell
$env:SUPABASE_TESTE_URL='http://127.0.0.1:54321'; $env:MAILPIT_TESTE_URL='http://127.0.0.1:54324'; $env:SUPABASE_TESTE_KEY=(npx supabase status -o json | ConvertFrom-Json).PUBLISHABLE_KEY; flutter test test/integracao
```

> **macOS / Linux:**
> ```bash
> export SUPABASE_TESTE_URL=http://127.0.0.1:54321 MAILPIT_TESTE_URL=http://127.0.0.1:54324
> export SUPABASE_TESTE_KEY=$(npx supabase status -o env | grep '^PUBLISHABLE_KEY=' | cut -d'"' -f2)
> flutter test test/integracao
> ```

**Compilação de produção para a web:**

```powershell
flutter build web --release --dart-define-from-file=env/web.json
```

| Conjunto | Quantidade | Última verificação |
|---|---|---|
| Unidade e tela (`flutter test`) | 212 testes | ✅ aprovados |
| Integração com Supabase local | 51 testes | ✅ aprovados |
| Banco de dados (pgTAP) | 150 asserções | ✅ aprovadas |

**Testes manuais:** [`docs/manual-execucao-e-testes.md`](docs/manual-execucao-e-testes.md) traz um
checklist com o resultado esperado de cada funcionalidade. Use **somente dados fictícios**.

---

## 9. Configurações e serviços externos

### 9.1 Arquivos de configuração (`env/*.json`)

O app lê a configuração na compilação (`--dart-define-from-file`). Os modelos versionados são
[`env/exemplo.json`](env/exemplo.json) e
[`env/exemplo-android-teste.json`](env/exemplo-android-teste.json). **Todos os outros arquivos
`env/*.json` são ignorados pelo Git.**

| Variável | Obrigatória | Descrição |
|---|---|---|
| `SUPABASE_URL` | Sim* | Endereço da API. Local: `http://127.0.0.1:54321`. Na nuvem: `https://<projeto>.supabase.co` (HTTPS obrigatório). *No APK de teste fica vazio: o endereço é informado no celular. |
| `SUPABASE_PUBLISHABLE_KEY` | Sim | Chave **pública** (`sb_publishable_...`). O app **recusa** chaves secretas. |
| `GOOGLE_WEB_CLIENT_ID` | Não | Client ID OAuth **Web** do Google Cloud, para o Google Agenda. |
| `SERVIDOR_CONFIGURAVEL` | Não | `true` só no APK de teste (seção 7.2). |

> **Nunca** coloque a *secret key* ou a *service_role key* do Supabase no app nem no repositório:
> tudo o que vai no app pode ser lido por qualquer pessoa. A proteção dos dados vem das regras do
> banco (RLS).

### 9.2 Supabase

- **Local (padrão):** já configurado em `supabase/config.jsonc` (senha mínima de 8 caracteres com
  letras e números, confirmação de e-mail obrigatória e e-mails em português).
- **Na nuvem (para uso real, ainda não criado):** criar um projeto no Supabase (região
  `sa-east-1`, São Paulo), aplicar as migrations (`npx supabase link` e `npx supabase db push`),
  copiar os modelos de `supabase/templates/` em *Authentication → Emails* e configurar um SMTP
  próprio. **Não** rode o `seed.sql` na nuvem.

### 9.3 Google Agenda (opcional)

O app usa o escopo mínimo `calendar.app.created`: só acessa o calendário "Atendimentos" que ele
mesmo cria, nunca a agenda pessoal. Nenhum token do Google é guardado pelo app ou pelo banco.

**Na web:**
1. No [Google Cloud Console](https://console.cloud.google.com), crie um projeto e ative a
   **Google Calendar API** (APIs e serviços → Biblioteca).
2. Em **Google Auth Platform**: preencha o *Branding*; em *Público-alvo* deixe **"Em teste"** e
   adicione sua conta em **Usuários de teste**; em *Clientes*, crie um cliente **Aplicativo da Web**
   com a origem JavaScript `http://localhost:8765`.
3. Copie o **ID do cliente** para `GOOGLE_WEB_CLIENT_ID` no seu `env/web.json` (**nunca** copie a
   "chave secreta do cliente") e reinicie o app.
4. No app: **⚙ Configurações → Conectar Google Agenda**. O aviso "O Google não verificou este
   app" é esperado no modo de teste: clique em **Continuar**.

**No Android (ainda não configurado nem testado):** é preciso um segundo cliente OAuth do tipo
**Android**, com o pacote `br.com.agendanexo.app` e o **SHA-1** do certificado que assina o APK
(o de debug aparece com `cd android; .\gradlew signingReport`). No APK de teste o Google Agenda
aparece como "Indisponível neste ambiente".

---

## 10. Problemas comuns e soluções

| Problema | Causa provável | Solução |
|---|---|---|
| `flutter` (ou `git`, `node`, `docker`) "não é reconhecido" | PowerShell aberto antes da instalação, ou Path errado | Feche e abra o PowerShell. Confira se `C:\dev\flutter\bin` está no Path (seção 5.1). |
| `flutter devices` não mostra o Chrome | Chrome ausente ou em outro local | Instale o Chrome, ou defina a variável `CHROME_EXECUTABLE` com o caminho do `chrome.exe`. |
| `npx supabase start` falha falando de Docker | Docker Desktop fechado ou iniciando | Abra o Docker Desktop, espere "Engine running" e rode de novo. |
| `bind: ... forbidden by its access permissions` ao iniciar o Supabase | O Windows reservou as portas 54321–54327 (serviço WinNAT) | Em um PowerShell **como administrador**: `net stop winnat` e depois `net start winnat`. Rode `npx supabase start` de novo. |
| Página em branco e o PowerShell mostra "Configuração ausente" ou "deve ser a chave pública" | `env/web.json` ausente ou errado | Refaça a seção 5.5. A chave começa com `sb_publishable_`. |
| "Sem conexão com o servidor" no app | Supabase local parado | `npx supabase start` (com o Docker aberto). |
| `Failed to bind web development server` | Porta 8765 ocupada | Feche a outra execução do Flutter. Para ver quem usa a porta: `Get-NetTCPConnection -LocalPort 8765`. |
| O código de confirmação não chega | E-mails locais não saem do computador | Abra o Mailpit: http://127.0.0.1:54324. |
| Não consigo entrar com a conta de demonstração | O banco foi criado antes da existência do seed | Rode `npx supabase db reset` (apaga os dados locais) ou crie uma conta nova. |
| Celular: "Não foi possível conectar" na tela "Servidor de teste" | Rede, firewall ou Supabase parado | Mesmo Wi-Fi nos dois aparelhos, rede do Windows como **privada**, regra do firewall criada (seção 7.2) e Supabase rodando. Teste no navegador do celular: `http://<IP>:54321/auth/v1/health` deve responder (mesmo que com erro de chave). |
| Celular: "Instalação bloqueada" | Instalação de fontes desconhecidas | Permita instalar a partir do app usado para abrir o APK (roteiro Android, seção 2). |
| `flutter doctor` reclama de licenças do Android | Licenças não aceitas | `flutter doctor --android-licenses` e responda `y`. |
| Erros de arquivo travado ao compilar | Projeto em pasta sincronizada (OneDrive, Dropbox) | Clone em uma pasta fora da sincronização, como `C:\projetos`. |
| Google: janela não abre, `origin_mismatch` ou `access_denied` | Pop-up bloqueado, origem não cadastrada ou conta fora dos testadores | Permita pop-ups para `localhost:8765`, cadastre exatamente `http://localhost:8765` e inclua a conta em **Usuários de teste**. |

## 11. Estado do projeto e limitações

**Testado no computador (Chrome) e por testes automatizados:** todas as funcionalidades da
seção 2, inclusive regras no banco, isolamento entre usuários, erros de conexão e telas em tamanho
de celular, tablet e computador.

**Android:** o projeto compila (APK de teste gerado e testes automatizados aprovados), mas
**ainda não foi validado em um aparelho físico** — use o
[roteiro de teste Android](docs/roteiro-teste-android.md).

**Limitações conhecidas:**
- Ainda não há um Supabase na nuvem: os dados ficam no Supabase local (Docker) de cada computador.
- Google Agenda: o app Google está em **modo de teste** (só contas testadoras conectam); no Android
  falta o cliente OAuth com SHA-1; na web a autorização dura cerca de 1 hora; a sincronização só
  acontece com o app aberto; mudanças feitas direto no Google não voltam para o app.
- Exclusão da própria conta (LGPD) ainda não implementada.
- Na web, o endereço na barra do navegador nem sempre muda ao navegar entre telas.

## 12. Segurança e privacidade

- **Isolamento por usuário:** Row Level Security em todas as tabelas, com testes automáticos que
  comprovam que um psicólogo não lê, altera nem exclui dados de outro.
- **O banco é a autoridade:** formato de telefone e e-mail, horário no passado, sobreposição e
  bloqueios são validados também no banco.
- **Indicadores sem dados pessoais:** a função de indicadores devolve só números agregados.
- **Google:** os eventos levam só "Atendimento" e o horário (sem nome, contato ou descrição).
- **Segredos fora do repositório:** `env/*.json` reais são ignorados pelo Git; o app aceita só a
  chave pública do Supabase; nenhum token do Google é armazenado.
- **Dados fictícios:** use apenas dados inventados em desenvolvimento, testes e demonstrações. O
  app não é um sistema clínico certificado; o psicólogo é o controlador dos dados perante a LGPD.

## 13. Equipe

- Felipe Yan Cirino Gutierrez
- Gabriel Augusto da Ressurreição
- Rian Marques Cassiano
- Vinicius da Silva Lima

**Licença:** _a definir._
