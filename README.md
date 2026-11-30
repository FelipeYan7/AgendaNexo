# AgendaNexo

**Agenda de atendimentos para psicólogos(as)**: um aplicativo Flutter para organizar pacientes e
sessões, com banco de dados na nuvem e sincronização opcional com o Google Agenda.

> Projeto acadêmico da disciplina **Programação para Dispositivos Móveis** da **USCS**
> (Universidade Municipal de São Caetano do Sul), sob orientação do Prof. Me. Raphael Lopes de Souza.

---

## Sumário

1. [Apresentação](#1-apresentação)
2. [Sobre o sistema](#2-sobre-o-sistema)
3. [Funcionalidades](#3-funcionalidades)
4. [Tecnologias](#4-tecnologias)
5. [Estrutura do projeto](#5-estrutura-do-projeto)
6. [Instalação](#6-instalação)
7. [Execução](#7-execução)
8. [Configurações](#8-configurações)
9. [Testes](#9-testes)
10. [Solução de problemas](#10-solução-de-problemas)
11. [Estado do projeto](#11-estado-do-projeto)
12. [Segurança e privacidade](#12-segurança-e-privacidade)
13. [Equipe e licença](#13-equipe-e-licença)

---

## 1. Apresentação

Muitos psicólogos(as) autônomos ainda controlam a agenda em papel, planilhas ou aplicativos de
mensagem. Isso causa horários duplicados, esquecimentos e dificuldade para remarcar sessões.

O **AgendaNexo** reúne em um só lugar:

- o **cadastro dos pacientes** (apenas dados de contato);
- a **agenda de atendimentos**, com calendário e regras que impedem conflitos de horário;
- a **cópia automática dos horários no Google Agenda**, para o profissional ver a agenda também no
  celular ou no computador, sem expor dados dos pacientes.

## 2. Sobre o sistema

**Para quem é:** psicólogos(as) que atendem em consultório próprio e precisam de uma agenda simples
e confiável.

**Como funciona:**

1. O psicólogo cria uma conta com e-mail e senha e confirma o e-mail com um código de 6 dígitos.
2. Cadastra seus pacientes (nome, telefone e, opcionalmente, e-mail).
3. Agenda atendimentos escolhendo paciente, data, horário e duração.
4. Consulta a agenda em um calendário mensal ou semanal e edita ou exclui atendimentos.
5. Se quiser, conecta o Google Agenda: os atendimentos aparecem em um calendário próprio chamado
   "Atendimentos", apenas com o título "Atendimento" e o horário.

Cada psicólogo enxerga **somente os próprios dados**. Isso é garantido pelo banco de dados (Row
Level Security), não apenas pelo aplicativo.

**O app não guarda informações clínicas** (prontuário, anotações de sessão, diagnósticos): somente
dados de contato e de agendamento.

**Plataformas:** o desenvolvimento e os testes atuais são feitos pelo **navegador Google Chrome
(Flutter Web)**. O projeto Android está mantido no repositório para compilação futura, mas **não é
necessário** para executar o sistema.

## 3. Funcionalidades

### Implementadas

| Área | O que o usuário pode fazer |
|---|---|
| **Conta** | Criar conta, confirmar o e-mail por código, entrar, sair (com confirmação), recuperar a senha por código e definir uma nova senha. A sessão continua ativa ao recarregar a página. |
| **Pacientes** | Cadastrar, editar, buscar (por nome sem diferenciar acentos, por telefone ou por e-mail), desativar e reativar, e excluir pacientes sem atendimentos. Telefone com máscara `(11) 98888-7777`. |
| **Agendamentos** | Criar e editar na mesma tela; escolher um paciente ou cadastrar um novo sem sair do formulário; definir data, horário e duração (padrão de 50 min); marcar a situação (agendado, realizado, cancelado ou falta). |
| **Regras da agenda** | Não permite agendar no passado nem sobrepor dois atendimentos. Um atendimento cancelado libera o horário. Paciente com atendimentos não pode ser excluído, apenas desativado. |
| **Agenda** | Calendário em português (mês ou semana) com marcadores; ao tocar em um dia, lista os atendimentos em ordem de horário, com opções de editar e excluir (com confirmação). |
| **Google Agenda** *(opcional)* | Conectar a conta Google, enviar os atendimentos, atualizar o mesmo evento ao remarcar, removê-lo ao cancelar ou excluir, mostrar o estado de sincronização em cada atendimento e desconectar. |

### Requisitos da disciplina

| Requisito | Situação |
|---|---|
| RF01 Botão "Cadastrar agendamento" · RF02 Botão "Ver agenda" | ✅ Tela inicial |
| RF03 BI de acompanhamento (opcional) | ⏳ Não implementado |
| RF04–RF08 Nome, telefone, e-mail opcional, data e hora | ✅ Os dados do paciente ficam no cadastro de pacientes e são escolhidos no agendamento |
| RF09 Criar · RF10 Editar na mesma tela | ✅ |
| RF11 Calendário com lista do dia · RF12 Editar/excluir com confirmação | ✅ |
| RN01 Campos obrigatórios e e-mail válido · RN02 Sem horário passado · RN03 Sem conflito de horário | ✅ Validados no app **e** no banco |
| RNF01 Paleta fria · RNF02 Minimalista · RNF03 Flutter | ✅ |

**Adaptações em relação ao relatório inicial do grupo:**
- a API usada é a do **Supabase** (REST/PostgREST), e não o JSON Server, com edição via `PATCH`;
- os pacientes viraram um cadastro próprio, e o agendamento aponta para o paciente;
- o horário passou a ter início e fim, e a regra RN03 foi ampliada para "nenhuma sobreposição".

## 4. Tecnologias

| Tecnologia | Para que é usada |
|---|---|
| [Flutter](https://flutter.dev) 3.50 / Dart 3.14 | Framework do aplicativo (interface e lógica) |
| [`material_ui`](https://pub.dev/packages/material_ui) | Componentes visuais Material 3 (paleta fria) |
| [Supabase](https://supabase.com) | Banco PostgreSQL, autenticação e API REST |
| `supabase_flutter` | Biblioteca oficial para usar o Supabase no Flutter |
| PostgreSQL + RLS | Isolamento dos dados de cada psicólogo e regras de negócio no banco |
| pgTAP | Testes automatizados das regras e da segurança do banco |
| Docker | Executa o Supabase localmente durante o desenvolvimento |
| Node.js (`npx`) | Executa a Supabase CLI sem instalação global |
| Google Calendar API v3 + OAuth 2.0 (`google_sign_in`, `googleapis`) | Sincronização com o Google Agenda |
| `provider` | Injeção de dependências e estado das telas |
| `go_router` | Navegação entre telas e redirecionamento por login |
| `table_calendar` | Calendário da agenda |
| `flutter_secure_storage` | Guarda a sessão de forma cifrada |
| `intl` | Datas e horas em português |
| Mailpit (incluso no Supabase local) | Recebe os e-mails de teste (códigos de confirmação) sem enviar nada de verdade |

## 5. Estrutura do projeto

```
AgendaNexo/
├── lib/                        # Código do aplicativo
│   ├── main.dart               # Ponto de entrada
│   ├── aplicativo/             # Montagem das dependências, rotas e navegação
│   ├── configuracao/           # Leitura das variáveis de ambiente (env/*.json)
│   ├── nucleo/                 # Validações, formatação, resultado de operações e tema visual
│   ├── dominio/modelos/        # Paciente e Agendamento
│   ├── dados/
│   │   ├── servicos/           # Acesso direto ao Supabase e ao Google
│   │   └── repositorios/       # Regras de acesso aos dados (autenticação, pacientes, agenda, sincronização)
│   └── apresentacao/           # Telas e controladores, organizados por funcionalidade
│       ├── comum/              # Componentes reutilizáveis (botões, campos, diálogos)
│       ├── autenticacao/  inicio/  pacientes/  agendamentos/  configuracoes/
├── test/                       # Testes automatizados (espelham a pasta lib/)
│   ├── falsos/                 # Implementações em memória usadas nos testes
│   └── integracao/             # Testes contra o Supabase local real
├── supabase/
│   ├── migrations/             # Criação das tabelas, regras e permissões (SQL)
│   ├── tests/                  # Testes do banco (pgTAP)
│   ├── templates/              # E-mails de confirmação e recuperação de senha
│   └── config.jsonc            # Configuração do Supabase local
├── env/
│   └── exemplo.json            # Modelo das variáveis de ambiente (copie para env/web.json)
├── web/                        # Página e ícones da versão web
├── android/                    # Projeto Android (para compilação futura)
├── docs/                       # Manual de execução e checklist de testes
└── atividade_projeto_semestral-v2.pdf, Projeto de Dispositivos Móveis ... .docx.txt   # Documentos da disciplina
```

**Arquitetura em camadas:** cada tela (`apresentacao/`) conversa com um **controlador**, que usa um
**repositório** (`dados/repositorios/`), que por sua vez usa os **serviços** de acesso ao Supabase e
ao Google. Assim, a interface não acessa o banco diretamente, as regras ficam em um lugar só e os
testes podem trocar o banco real por versões em memória.

## 6. Instalação

> O tempo estimado na primeira vez é de 30 a 60 minutos, a maior parte em downloads.
> Não é necessário Android Studio, SDK Android nem celular conectado.

### 6.1 Pré-requisitos

Instale os programas abaixo. Depois de cada instalação, **feche e abra o terminal de novo**.

| Programa | Versão | Como instalar |
|---|---|---|
| **Git** | qualquer recente | [git-scm.com/downloads](https://git-scm.com/downloads) |
| **Google Chrome** | qualquer recente | [google.com/chrome](https://www.google.com/chrome/) |
| **Flutter** | **3.50 ou mais novo** | [docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install): escolha seu sistema e o alvo **Web** |
| **Docker** | Docker Desktop (Windows/macOS) ou Docker Engine (Linux) | [docker.com/get-started](https://www.docker.com/get-started/). No Windows, aceite ativar o **WSL 2** se for solicitado. |
| **Node.js** | LTS recente (testado com a 26) | [nodejs.org](https://nodejs.org) |

**Instalando o Flutter no Windows (resumo):**
1. Baixe o arquivo `.zip` do Flutter na página oficial.
2. Extraia em `C:\dev\flutter`. Evite pastas com espaço, acento ou sincronizadas pelo OneDrive.
3. Adicione `C:\dev\flutter\bin` à variável **Path** do usuário: menu Iniciar → "Editar as
   variáveis de ambiente para sua conta" → Path → Editar → Novo.
4. Abra um **novo** PowerShell e confira:

```powershell
flutter --version
```

Confira também as outras ferramentas:

```powershell
git --version
```
```powershell
node --version
```
```powershell
docker --version
```

> Em macOS e Linux, use o **Terminal**. Os comandos `flutter`, `git`, `node` e `docker` são os
> mesmos.

### 6.2 Baixar o projeto

Escolha uma pasta fora do OneDrive (por exemplo `C:\projetos`) e clone o repositório:

```powershell
git clone https://github.com/FelipeYan7/AgendaNexo.git
```
```powershell
cd AgendaNexo
```

### 6.3 Instalar as dependências do Flutter

```powershell
flutter pub get
```

Confira se o Chrome é reconhecido. Deve aparecer uma linha `Chrome (web)`:

```powershell
flutter devices
```

### 6.4 Iniciar o banco de dados local (Supabase)

1. Abra o **Docker Desktop** e espere aparecer **"Engine running"**. No Linux, basta o serviço do
   Docker estar ativo.
2. Na pasta do projeto, execute:

```powershell
npx supabase start
```

Na primeira vez, esse comando baixa as imagens do Docker (alguns GB) e pode levar vários minutos.
Se o `npx` perguntar `Ok to proceed? (y)`, digite `y` e tecle Enter. Ao final, aparecem os endereços
dos serviços locais. Os mais importantes são:

| Serviço | Endereço |
|---|---|
| API do Supabase | http://127.0.0.1:54321 |
| Supabase Studio (ver as tabelas) | http://127.0.0.1:54323 |
| Mailpit (e-mails de teste) | http://127.0.0.1:54324 |

O banco é criado automaticamente com todas as tabelas e regras, a partir de `supabase/migrations`.

### 6.5 Criar o arquivo de configuração `env/web.json`

O aplicativo precisa saber o endereço do banco e a **chave pública** do Supabase. Esse arquivo
**não vai para o Git**: cada pessoa cria o seu. O comando abaixo gera o arquivo automaticamente a
partir do Supabase local.

**Windows (PowerShell):**
```powershell
$status = npx supabase status -o json | ConvertFrom-Json; $config = [ordered]@{ SUPABASE_URL = 'http://127.0.0.1:54321'; SUPABASE_PUBLISHABLE_KEY = $status.PUBLISHABLE_KEY; GOOGLE_WEB_CLIENT_ID = '' }; [IO.File]::WriteAllText("$PWD\env\web.json", ($config | ConvertTo-Json))
```

**macOS / Linux (Terminal):**
```bash
CHAVE=$(npx supabase status -o env | grep '^PUBLISHABLE_KEY=' | cut -d'"' -f2)
cat > env/web.json <<EOF
{
  "SUPABASE_URL": "http://127.0.0.1:54321",
  "SUPABASE_PUBLISHABLE_KEY": "$CHAVE",
  "GOOGLE_WEB_CLIENT_ID": ""
}
EOF
```

Confira o resultado. A chave deve começar com `sb_publishable_`:

```powershell
Get-Content env\web.json
```

> `GOOGLE_WEB_CLIENT_ID` vazio é normal: tudo funciona, exceto a integração com o Google Agenda,
> que aparece como "Indisponível neste ambiente". Para ativá-la, veja a [seção 8.3](#83-google-agenda-opcional).

## 7. Execução

Com o Docker e o Supabase local ligados (seção 6.4), na pasta do projeto:

**1. Verifique se a porta 8765 está livre.** O app usa essa porta porque ela é a autorizada no
Google.

```powershell
Get-NetTCPConnection -LocalPort 8765 -State Listen -ErrorAction SilentlyContinue
```

Se nada aparecer, a porta está livre. No macOS ou Linux, use `lsof -i :8765`.

**2. Execute o aplicativo no Chrome:**

```powershell
flutter run -d chrome --web-port 8765 --dart-define-from-file=env/web.json
```

A primeira compilação leva cerca de 30 segundos. O Chrome abre sozinho em
**http://localhost:8765**. Não feche o terminal: ele mostra os comandos do Flutter (`r` recarrega
o código, `R` reinicia e `q` encerra).

**3. Primeiro acesso:**
1. Na tela de login, toque em **Criar conta** e use dados fictícios (ex.: `teste@exemplo.test`).
2. Abra o **Mailpit** em http://127.0.0.1:54324, abra o e-mail "seu código de confirmação" e digite
   o código no app.
3. Pronto: você está na tela inicial.

**4. Para encerrar:**
- tecle `q` no terminal do Flutter;
- opcionalmente, pare o Supabase. Os dados são mantidos:

```powershell
npx supabase stop
```

**Para executar de novo em outro dia:** abra o Docker Desktop, entre na pasta do projeto e rode
`npx supabase start` e depois o `flutter run` do passo 2.

## 8. Configurações

### 8.1 Variáveis de ambiente (`env/*.json`)

O app lê a configuração em tempo de compilação, pelo parâmetro `--dart-define-from-file`. O modelo
está em [`env/exemplo.json`](env/exemplo.json).

| Variável | Obrigatória | Descrição |
|---|---|---|
| `SUPABASE_URL` | Sim | Endereço da API. Local: `http://127.0.0.1:54321`. Na nuvem: `https://<projeto>.supabase.co`, e nesse caso é obrigatório usar `https`. |
| `SUPABASE_PUBLISHABLE_KEY` | Sim | Chave **pública** do Supabase (`sb_publishable_...`). O app **recusa** chaves secretas. |
| `GOOGLE_WEB_CLIENT_ID` | Não | Client ID OAuth **Web** do Google Cloud, para ativar o Google Agenda. |

Todos os arquivos `env/*.json`, exceto o `exemplo.json`, são ignorados pelo Git.

> **Nunca** coloque a *secret key* ou a *service_role key* do Supabase no app nem no repositório: o
> que vai para o app pode ser lido por qualquer pessoa. A segurança dos dados vem das regras do
> banco (RLS).

### 8.2 Supabase

- **Local (padrão para desenvolvimento):** já vem configurado em `supabase/config.jsonc`, com senha
  mínima de 8 caracteres (letras e números), confirmação de e-mail obrigatória e templates de
  e-mail em português.
- **Na nuvem (para uso real):** ainda não está configurado. Será preciso criar um projeto no
  Supabase (região `sa-east-1`, São Paulo), aplicar as migrations (`npx supabase db push`), copiar
  os templates de `supabase/templates/` em *Authentication → Emails* e configurar um serviço de
  envio de e-mails (SMTP).

### 8.3 Google Agenda (opcional)

A integração usa OAuth 2.0 com o escopo mínimo `calendar.app.created`: o app só acessa o calendário
"Atendimentos" que ele mesmo cria, e nunca a agenda pessoal. Nenhum token do Google é gravado pelo
app ou pelo banco.

Há duas formas de ativar:

**A. Usar o projeto Google Cloud da equipe:**
1. Peça ao responsável para incluir a sua conta Google em **Usuários de teste** (Google Cloud →
   Google Auth Platform → Público-alvo).
2. Receba o Client ID e preencha `GOOGLE_WEB_CLIENT_ID` no seu `env/web.json`.

**B. Criar o seu próprio projeto no [Google Cloud Console](https://console.cloud.google.com):**
1. Crie um projeto, sem precisar ativar o teste pago.
2. Em **APIs e serviços → Biblioteca**, ative a **Google Calendar API**.
3. Em **Google Auth Platform**:
   - **Branding:** nome do app e e-mail de suporte;
   - **Público-alvo:** status "Em teste", com a sua conta em **Usuários de teste**;
   - **Clientes → Criar cliente:** tipo **Aplicativo da Web**, com a origem JavaScript autorizada
     `http://localhost:8765`.
4. Copie o **ID do cliente** para `GOOGLE_WEB_CLIENT_ID`. **Nunca** copie a "chave secreta do
   cliente".

Depois, reinicie o app e use **⚙ Configurações → Conectar Google Agenda**. Na tela "O Google não
verificou este app", clique em **Continuar**: esse aviso é esperado no modo de teste.

## 9. Testes

### 9.1 Testes automatizados

Execute na pasta do projeto:

```powershell
flutter analyze
```
```powershell
flutter test
```

O `flutter analyze` deve terminar com `No issues found!`. O `flutter test` executa os **testes de
unidade e de tela** (validações, regras, controladores e fluxos completos das telas com dados em
memória). Os testes de integração aparecem como "pulados" (~): eles precisam do Supabase local.

**Testes de integração** contra o Supabase local real (criam usuários fictícios, leem os códigos
no Mailpit e verificam isolamento entre psicólogos, regras RN02/RN03 e a sincronização com um Google
simulado):

Windows (PowerShell):
```powershell
$env:SUPABASE_TESTE_URL='http://127.0.0.1:54321'; $env:MAILPIT_TESTE_URL='http://127.0.0.1:54324'; $env:SUPABASE_TESTE_KEY=(npx supabase status -o json | ConvertFrom-Json).PUBLISHABLE_KEY; flutter test test/integracao
```

macOS / Linux:
```bash
export SUPABASE_TESTE_URL=http://127.0.0.1:54321 MAILPIT_TESTE_URL=http://127.0.0.1:54324
export SUPABASE_TESTE_KEY=$(npx supabase status -o env | grep '^PUBLISHABLE_KEY=' | cut -d'"' -f2)
flutter test test/integracao
```

**Testes do banco** (segurança RLS, isolamento entre usuários e regras de negócio, com pgTAP):

```powershell
npx supabase test db
```

**Compilação de produção para a web:**

```powershell
flutter build web --release --dart-define-from-file=env/web.json
```

| Conjunto | Quantidade | Resultado na última verificação |
|---|---|---|
| Unidade e tela (`flutter test`) | 102 testes | ✅ aprovados |
| Integração com Supabase local (`test/integracao`) | 29 testes | ✅ aprovados |
| Banco de dados (pgTAP) | 52 asserções | ✅ aprovadas |

### 9.2 Testes manuais

O arquivo [`docs/manual-execucao-e-testes.md`](docs/manual-execucao-e-testes.md) traz um
**checklist completo**, com o resultado esperado de cada teste, para conta, pacientes, agendamentos,
Google Agenda e segurança. Use **somente dados fictícios** (ex.: `Ana Fictícia`, `11988887777`,
`ana@exemplo.test`).

## 10. Solução de problemas

| Problema | Causa provável | Solução |
|---|---|---|
| `flutter` (ou `node`, `docker`) não é reconhecido | O terminal foi aberto antes da instalação | Feche e abra o terminal. Confira se `C:\dev\flutter\bin` está no Path. |
| `flutter devices` não mostra o Chrome | Chrome não instalado ou fora do local padrão | Instale o Chrome. Se ele estiver em outro local, defina a variável `CHROME_EXECUTABLE` com o caminho do `chrome.exe`. |
| `npx supabase start` falha com erro de Docker | Docker Desktop fechado ou ainda iniciando | Abra o Docker Desktop, espere "Engine running" e rode de novo. |
| Erro de porta em uso ao iniciar o Supabase | Outra instância do Supabase em execução | Rode `npx supabase stop` e depois `npx supabase start`. |
| A página fica em branco e o terminal mostra "Configuração ausente" ou "deve ser a chave pública" | `env/web.json` ausente, incompleto ou com a chave errada | Refaça a seção 6.5 e confira se a chave começa com `sb_publishable_`. |
| "Sem conexão com o servidor" no app | Supabase local parado | Rode `npx supabase start`. |
| `Failed to bind web development server` | Porta 8765 ocupada | Feche a outra execução do Flutter, ou veja quem usa a porta (seção 7). |
| O código de confirmação não chega | Os e-mails locais não saem do computador | Abra o Mailpit: http://127.0.0.1:54324. |
| "Configurações → Google Agenda: Indisponível" | `GOOGLE_WEB_CLIENT_ID` vazio | Normal sem Google. Para ativar, veja a seção 8.3. |
| A janela do Google não abre | Popup bloqueado pelo Chrome | Permita pop-ups para `localhost:8765` (ícone na barra de endereço). |
| Erro `origin_mismatch` ou `redirect_uri_mismatch` | Origem não cadastrada no Google Cloud | Cadastre exatamente `http://localhost:8765` no cliente OAuth Web. |
| Erro `access_denied` no Google | Conta fora da lista de testadores | Inclua a conta em **Usuários de teste** no Google Cloud. |
| Erros estranhos de arquivo travado ao compilar | Projeto em pasta sincronizada (OneDrive, Dropbox) | Clone o projeto em uma pasta fora da sincronização, como `C:\projetos`. |

## 11. Estado do projeto

**Disponível e testado:** contas com confirmação de e-mail e recuperação de senha, pacientes,
agendamentos (RF01, RF02, RF04–RF12), agenda com calendário, regras RN01–RN03 no app e no banco,
isolamento entre psicólogos e sincronização com o Google Agenda (testada com uma conta Google real
na web).

**Limitações conhecidas:**
- Execução e testes feitos no **navegador**. O projeto Android existe, mas ainda não foi validado em
  aparelho, e a integração Google no Android exige um cliente OAuth Android (SHA-1).
- Os dados usam o **Supabase local** (Docker). Não há ainda um ambiente na nuvem publicado.
- Na web, a autorização do Google dura cerca de 1 hora e é perdida ao recarregar a página. A agenda
  então mostra o botão **Sincronizar**, que pede a autorização de novo.
- A sincronização com o Google acontece com o app aberto (ao abrir, ao voltar para o app, ao salvar
  e pelo botão "Sincronizar").
- O app do Google está em **modo de teste**: só contas cadastradas como testadoras conseguem
  conectar.
- Alterações feitas diretamente no Google Agenda não voltam para o app: o banco é a fonte de
  verdade.
- Ao navegar entre telas na web, o endereço na barra do navegador não muda.

**Em desenvolvimento / planejado:**
- RF03, o painel de BI (opcional);
- projeto Supabase na nuvem e publicação;
- exclusão da própria conta (LGPD);
- validação e build para Android;
- título configurável dos eventos no Google (ex.: iniciais do paciente).

## 12. Segurança e privacidade

- **Isolamento por usuário:** todas as tabelas têm Row Level Security, com uma regra por operação.
  Testes automáticos comprovam que um psicólogo não lê, altera nem exclui dados de outro.
- **O banco é a autoridade:** as validações também existem no banco (formato do telefone e do
  e-mail, horários no passado, conflitos), não só no app.
- **Minimização no Google:** os eventos levam só "Atendimento" e o horário, sem nome, telefone,
  e-mail, convidados ou descrição.
- **Segredos fora do repositório:** os arquivos `env/*.json` são ignorados pelo Git, o app aceita
  apenas a chave pública do Supabase e nenhum token do Google é armazenado.
- **Sessão:** guardada cifrada (`flutter_secure_storage`). Na web, a chave de cifragem fica no
  próprio navegador, o que protege contra leitura casual, mas não contra scripts maliciosos na
  página.
- **Dados fictícios:** use apenas dados fictícios em desenvolvimento, testes e demonstrações. O app
  não é um sistema clínico certificado: o psicólogo é o controlador dos dados perante a LGPD.

## 13. Equipe e licença

**Integrantes:**

- Felipe Yan Cirino Gutierrez
- Gabriel Augusto da Ressurreição
- Rian Marques Cassiano
- Vinicius da Silva Lima

**Licença:** _a definir._
