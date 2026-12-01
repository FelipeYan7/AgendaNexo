# Roteiro de teste do AgendaNexo no celular Android

Este roteiro é para quem vai testar o **APK de teste** do AgendaNexo num celular
Android de verdade. Não é preciso saber programar. Separe uns 40 minutos.

> **O que este teste comprova:** o app já foi compilado para Android e testado
> automaticamente e no navegador do computador. O que **ainda não foi
> comprovado** é o funcionamento num aparelho físico — é exatamente isso que
> você vai verificar.

## 1. Antes de começar

Você vai precisar de:

- um **celular Android 7.0 ou mais novo** (quase todos os atuais servem);
- um **computador com o AgendaNexo instalado** e o **Supabase local rodando**
  (siga o [README](../README.md) até a etapa "Iniciar o Supabase local");
- o **celular e o computador na mesma rede Wi-Fi**;
- o arquivo **`AgendaNexo-teste.apk`**, enviado por quem preparou o teste.

### Descubra o endereço do computador

No computador com o Supabase rodando (Windows):

1. Abra o **PowerShell** (menu Iniciar → digite *PowerShell* → Enter).
2. Digite `ipconfig` e aperte Enter.
3. Procure o adaptador de rede **Wi-Fi** e anote o **Endereço IPv4**
   (algo como `192.168.0.15`).

No macOS: *Ajustes do Sistema → Wi-Fi → Detalhes → Endereço IP*.
No Linux: rode `hostname -I` e use o primeiro número.

### Libere a porta no firewall do Windows (uma vez só)

O celular precisa acessar a porta **54321** do computador. No PowerShell
**aberto como administrador** (botão direito → *Executar como
administrador*):

```powershell
New-NetFirewallRule -DisplayName "AgendaNexo Supabase local (teste)" -Direction Inbound -Protocol TCP -LocalPort 54321 -Action Allow -Profile Private
```

Use esta regra **apenas em redes privadas** (sua casa). Depois dos testes,
você pode removê-la:

```powershell
Remove-NetFirewallRule -DisplayName "AgendaNexo Supabase local (teste)"
```

## 2. Instalar o APK

1. Passe o arquivo `AgendaNexo-teste.apk` para o celular (cabo USB, Google
   Drive, e-mail ou WhatsApp para você mesmo).
2. No celular, toque no arquivo (pelo app **Arquivos** ou **Downloads**).
3. Se aparecer *"Instalação bloqueada"* ou *"Fontes desconhecidas"*, toque em
   **Configurações** e ative **Permitir desta fonte** para o app que você usou
   para abrir o arquivo. Volte e toque em **Instalar**.
4. Se o **Play Protect** avisar sobre um app desconhecido, toque em
   **Mais detalhes → Instalar mesmo assim**. Isso acontece porque o APK de
   teste não vem da Play Store.

> Se o celular disser que o app é incompatível, avise: este APK é para
> processadores de 64 bits (ARM64), que é o caso de praticamente todos os
> celulares dos últimos anos.

## 3. Primeira abertura: o servidor de teste

1. Abra o **AgendaNexo**. A primeira tela é **"Servidor de teste"**.
2. Digite o endereço que você anotou (ex.: `192.168.0.15`) e toque em
   **Conectar**.
3. Se aparecer *"Não foi possível conectar"*: confira se o Supabase está
   rodando no computador, se os dois aparelhos estão no mesmo Wi-Fi e se a
   regra do firewall foi criada.

## 4. Roteiro de testes

Marque cada item na ficha da seção 5. Se algo der errado, tire um **print**
(botões *Liga/Desliga + Volume para baixo*).

| # | O que fazer | O que deve acontecer |
|---|---|---|
| 1 | Abrir o app depois de instalar | Abre sem fechar sozinho; aparece "Servidor de teste" |
| 2 | Conectar ao servidor (seção 3) | Vai para a tela "Bem-vindo(a) de volta" |
| 3 | Entrar com **demo@exemplo.test** e a senha de demonstração do README | Abre a tela inicial "Olá, Psicóloga" |
| 4 | Tocar em **Pacientes** e buscar "ana" | Aparece "Ana Fictícia Souza" |
| 5 | **Novo paciente**: salvar sem nome; depois preencher nome, telefone e salvar | Primeiro mostra erros; depois "Paciente cadastrado." |
| 6 | Abrir o paciente criado, mudar o telefone e salvar | "Paciente atualizado." |
| 7 | Voltar e tocar em **Ver agenda** | Calendário do mês com barrinhas coloridas e legenda |
| 8 | Tocar em **Semana** e depois em **Mês** | O calendário alterna entre semana e mês |
| 9 | Tocar num dia útil do próximo mês e em **Novo agendamento** | Formulário com a data do dia escolhido |
| 10 | Escolher paciente e um horário já ocupado (ex.: 09:00) e **Agendar** | Mensagem "Já existe um atendimento nesse horário" |
| 11 | Trocar para 18:00 e **Agendar** | "Agendamento criado." e o item aparece no dia |
| 12 | Tocar no agendamento, mudar a **Situação** para *Cancelado* e salvar | O item aparece riscado, como cancelado |
| 13 | No menu ⋮ do item, **Excluir** e confirmar | "Agendamento excluído." |
| 14 | Na agenda, achar um dia com contorno cinza ou fundo cinza (bloqueio) | Ao tocar, aparece "Bloqueado · ..." |
| 15 | Achar um feriado (dia com círculo laranja) | Ao tocar, aparece o nome do feriado |
| 16 | **Configurações → Bloqueios → Novo bloqueio**, salvar um dia inteiro | O bloqueio aparece na lista; a agenda mostra o dia em cinza |
| 17 | **Configurações → Feriados → Novo feriado**, salvar | O feriado aparece na lista |
| 18 | Tela inicial → **Indicadores**, voltar um mês com a seta ‹ | Números e gráficos do mês; tocar numa barra mostra o valor |
| 19 | **Fechar o app de verdade** (tirar dos recentes) e abrir de novo | Continua logado e os dados criados continuam lá |
| 20 | **Girar o celular** (modo paisagem) nas telas de agenda e indicadores | Tudo continua visível, sem textos cortados |
| 21 | Aumentar a **fonte do sistema** (Configurações do Android → Tela → Tamanho da fonte) e abrir o app | Textos maiores, sem sobreposição grave |
| 22 | Desligar o Wi-Fi e abrir a agenda | Mensagem de falta de conexão com "Tentar novamente" |
| 23 | Religar o Wi-Fi e tocar em **Tentar novamente** | A agenda volta a carregar |
| 24 | Tela inicial → ícone de sair → **Sair** | Volta para a tela de login |

> O **Google Agenda** não faz parte deste teste: no Android ele exige uma
> configuração no Google Cloud que ainda não foi feita (veja o README).

## 5. Ficha de resultado

Copie esta ficha numa mensagem ou documento e preencha:

```
Testador(a):
Data:
Celular (marca e modelo):
Versão do Android (Configurações → Sobre o telefone):

Resultado de cada item (OK / FALHOU / NÃO TESTADO):
 1:   2:   3:   4:   5:   6:   7:   8:   9:  10:  11:  12:
13:  14:  15:  16:  17:  18:  19:  20:  21:  22:  23:  24:

Problemas encontrados (um por linha):
- Item nº __: o que fiz → o que aconteceu → o que eu esperava
  Print anexado: sim / não

O app fechou sozinho ou travou em algum momento? Onde?

Comentários gerais (lentidão, textos difíceis, sugestões):
```

Envie a ficha e os prints para quem preparou o teste.

## 6. Desinstalar a versão de teste

Segure o ícone do **AgendaNexo** → **Desinstalar** (ou *Configurações → Apps →
AgendaNexo → Desinstalar*). Isso apaga também o endereço do servidor e a
sessão guardados no celular. Os dados de teste ficam no Supabase local do
computador.
