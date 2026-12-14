// =============================================================================
// Gerador de Workspace para Interpretable Context Methodology (ICM)
// Linguagem: Free Pascal / Object Pascal (Linux e Windows com GUI nativa)
//
// Compilacao com Free Pascal (FPC):
//   Linux:   fpc icmCreatePt.pas
//   Windows: fpc icmCreatePt.pas
//
// Fluxo:
//   1. Pergunta se o usuario deseja:
//        1 - Modelo Simples (estrutura padrao icm-template)
//        2 - Modelo Completo (entrevista de 7 perguntas do SKILL.md)
//   2. Pede o nome da pasta e abre o seletor de diretorios nativo do SO
//      para escolher pelo mouse onde criar a estrutura.
//   3. Se Modelo 2, coleta as 7 perguntas de descoberta do SKILL.md e gera
//      o workspace completo personalizado.
// =============================================================================

program icmCreatePt;

{$IFDEF FPC}
  {$MODE OBJFPC}{$H+}
{$ENDIF}

{$IFDEF WINDOWS}
  {$APPTYPE GUI}
  {$R assets/icmCreate.res}
{$ENDIF}

uses
  SysUtils, Classes
  {$IFDEF WINDOWS}
  , Windows, ShlObj, ActiveX
  {$ELSE}
  , BaseUnix, Process
  {$ENDIF};

type
  TStringArray = array of string;

  TFullICMProfile = record
    Role: string;            // 1. Qual e a sua funcao?
    Deliverables: string;    // 2. Quais tipos de trabalho voce produz?
    Audiences: string;       // 3. Quem sao seus publicos e como o tom muda?
    Terminology: string;     // 4. Quais regras de terminologia sua equipe segue?
    WhatIsGood: string;      // 5. O que e considerado "bom"?
    CommonAIErrors: string;  // 6. Quais erros a IA continua cometendo?
    SourceMaterials: string; // 7. De quais materiais de origem voce parte?
  end;

// =============================================================================
// Utilitarios de Texto e Arquivo
// =============================================================================

function SlugifyFolderName(const RawName: string): string;
var
  S: string;
  i: Integer;
  c: Char;
  LastDash: Boolean;
begin
  S := Trim(RawName);
  // Substituicoes UTF-8 comuns em portugues
  S := StringReplace(S, 'á', 'a', [rfReplaceAll]);
  S := StringReplace(S, 'à', 'a', [rfReplaceAll]);
  S := StringReplace(S, 'â', 'a', [rfReplaceAll]);
  S := StringReplace(S, 'ã', 'a', [rfReplaceAll]);
  S := StringReplace(S, 'Á', 'a', [rfReplaceAll]);
  S := StringReplace(S, 'À', 'a', [rfReplaceAll]);
  S := StringReplace(S, 'Â', 'a', [rfReplaceAll]);
  S := StringReplace(S, 'Ã', 'a', [rfReplaceAll]);
  S := StringReplace(S, 'é', 'e', [rfReplaceAll]);
  S := StringReplace(S, 'ê', 'e', [rfReplaceAll]);
  S := StringReplace(S, 'É', 'e', [rfReplaceAll]);
  S := StringReplace(S, 'Ê', 'e', [rfReplaceAll]);
  S := StringReplace(S, 'í', 'i', [rfReplaceAll]);
  S := StringReplace(S, 'Í', 'i', [rfReplaceAll]);
  S := StringReplace(S, 'ó', 'o', [rfReplaceAll]);
  S := StringReplace(S, 'ô', 'o', [rfReplaceAll]);
  S := StringReplace(S, 'õ', 'o', [rfReplaceAll]);
  S := StringReplace(S, 'Ó', 'o', [rfReplaceAll]);
  S := StringReplace(S, 'Ô', 'o', [rfReplaceAll]);
  S := StringReplace(S, 'Õ', 'o', [rfReplaceAll]);
  S := StringReplace(S, 'ú', 'u', [rfReplaceAll]);
  S := StringReplace(S, 'Ú', 'u', [rfReplaceAll]);
  S := StringReplace(S, 'ç', 'c', [rfReplaceAll]);
  S := StringReplace(S, 'Ç', 'c', [rfReplaceAll]);
  S := LowerCase(S);

  Result := '';
  LastDash := False;
  for i := 1 to Length(S) do
  begin
    c := S[i];
    if ((c >= 'a') and (c <= 'z')) or ((c >= '0') and (c <= '9')) or (c = '_') then
    begin
      Result := Result + c;
      LastDash := False;
    end
    else if (c = ' ') or (c = '-') or (c = '/') then
    begin
      if (Result <> '') and (not LastDash) then
      begin
        Result := Result + '-';
        LastDash := True;
      end;
    end;
  end;

  while (Result <> '') and (Result[Length(Result)] = '-') do
    Delete(Result, Length(Result), 1);

  if Result = '' then
    Result := 'workspace';
end;

procedure SplitDeliverables(const InputStr: string; out Titles, Slugs: TStringArray);
var
  Parts: TStringList;
  Norm, Item, Slug: string;
  i, Count: Integer;
begin
  Norm := StringReplace(InputStr, ';', ',', [rfReplaceAll]);
  Parts := TStringList.Create;
  try
    Parts.Delimiter := ',';
    Parts.StrictDelimiter := True;
    Parts.DelimitedText := Norm;

    Count := 0;
    SetLength(Titles, Parts.Count);
    SetLength(Slugs, Parts.Count);

    for i := 0 to Parts.Count - 1 do
    begin
      Item := Trim(Parts[i]);
      if Item <> '' then
      begin
        Slug := SlugifyFolderName(Item);
        Titles[Count] := Item;
        Slugs[Count] := Slug;
        Inc(Count);
      end;
    end;

    SetLength(Titles, Count);
    SetLength(Slugs, Count);
  finally
    Parts.Free;
  end;

  if Length(Slugs) = 0 then
  begin
    SetLength(Titles, 4);
    SetLength(Slugs, 4);
    Titles[0] := 'Pesquisa e Analise';    Slugs[0] := 'pesquisa-e-analise';
    Titles[1] := 'Documentacao';          Slugs[1] := 'documentacao';
    Titles[2] := 'Comunicacao Interna';   Slugs[2] := 'comunicacao-interna';
    Titles[3] := 'Entregas Executivas';   Slugs[3] := 'entregas-executivas';
  end;
end;

function EscapeMarkdownCell(const S: string): string;
begin
  Result := StringReplace(S, '|', '\|', [rfReplaceAll]);
  Result := StringReplace(Result, #13, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' ', [rfReplaceAll]);
end;

function ValidateProjectName(const RawName: string): string;
var
  i: Integer;
  c: Char;
begin
  Result := Trim(RawName);
  if (Result = '') or (Result = '.') or (Result = '..') or (Pos('..', Result) > 0) then
    raise Exception.Create('Nome de pasta do projeto invalido: "' + RawName + '".');

  if Result[1] = '-' then
    raise Exception.Create('Nome da pasta do projeto nao pode comecar com "-": "' + RawName + '".');

  for i := 1 to Length(Result) do
  begin
    c := Result[i];
    if (Ord(c) < 32) or (c = '/') or (c = '\') or (c = ':') or
       (c = '*') or (c = '?') or (c = '"') or (c = '<') or (c = '>') or (c = '|') then
      raise Exception.Create('Nome da pasta do projeto contem caracteres proibidos: "' + RawName + '".');
  end;
end;

function ResolveSafeWorkspacePath(const BaseDir, ProjectName: string): string;
var
  SafeName, BaseAbs, BasePrefix, CandidateAbs: string;
begin
  SafeName := ValidateProjectName(ProjectName);
  if Trim(BaseDir) = '' then
    BaseAbs := ExpandFileName(GetCurrentDir)
  else
    BaseAbs := ExpandFileName(Trim(BaseDir));

  BasePrefix := IncludeTrailingPathDelimiter(BaseAbs);
  CandidateAbs := ExpandFileName(BasePrefix + SafeName);

  {$IFDEF WINDOWS}
  if LowerCase(Copy(CandidateAbs, 1, Length(BasePrefix))) <> LowerCase(BasePrefix) then
    raise Exception.Create('O caminho de destino escapa do diretorio base selecionado.');
  {$ELSE}
  if Copy(CandidateAbs, 1, Length(BasePrefix)) <> BasePrefix then
    raise Exception.Create('O caminho de destino escapa do diretorio base selecionado.');
  {$ENDIF}

  Result := CandidateAbs;
end;

procedure CreateICMFile(const FilePath, Content: string; Log: TStrings; var CreatedCount: Integer);
var
  DirPath: string;
  {$IFDEF WINDOWS}
  hFile: HANDLE;
  BytesWritten: DWORD;
  UTF8Data: AnsiString;
  WidePath: UnicodeString;
  {$ELSE}
  StatBuf: Stat;
  Fd: cint;
  UTF8Data: AnsiString;
  Written: ssize_t;
  {$ENDIF}
begin
  DirPath := ExtractFilePath(FilePath);
  if (DirPath <> '') and not DirectoryExists(DirPath) then
    ForceDirectories(DirPath);

  {$IFDEF WINDOWS}
  WidePath := UTF8Decode(FilePath);
  if GetFileAttributesW(PWideChar(WidePath)) <> INVALID_FILE_ATTRIBUTES then
  begin
    if Assigned(Log) then
      Log.Add('  [.] Ja existe: ' + FilePath);
    Exit;
  end;

  hFile := CreateFileW(PWideChar(WidePath), GENERIC_WRITE, 0, nil, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, 0);
  if hFile = INVALID_HANDLE_VALUE then
  begin
    if GetLastError = ERROR_FILE_EXISTS then
    begin
      if Assigned(Log) then
        Log.Add('  [.] Ja existe: ' + FilePath);
      Exit;
    end;
    raise Exception.Create('Falha ao criar arquivo: ' + FilePath);
  end;

  try
    UTF8Data := Content;
    if Length(UTF8Data) > 0 then
    begin
      BytesWritten := 0;
      if (not WriteFile(hFile, UTF8Data[1], DWORD(Length(UTF8Data)), BytesWritten, nil)) or
         (BytesWritten <> DWORD(Length(UTF8Data))) then
        raise Exception.Create('Falha ao gravar arquivo: ' + FilePath);
    end;
    Inc(CreatedCount);
    if Assigned(Log) then
      Log.Add('  [+] Criado: ' + FilePath);
  finally
    CloseHandle(hFile);
  end;
  {$ELSE}
  if fpLStat(FilePath, StatBuf) = 0 then
  begin
    if Assigned(Log) then
    begin
      if fpS_ISLNK(StatBuf.st_mode) then
        Log.Add('  [!] Symlink ignorado por seguranca: ' + FilePath)
      else
        Log.Add('  [.] Ja existe: ' + FilePath);
    end;
    Exit;
  end;

  Fd := fpOpen(FilePath, O_WrOnly or O_Creat or O_Excl or O_NoFollow, &644);
  if Fd < 0 then
  begin
    if fpGetErrno = ESysEEXIST then
    begin
      if Assigned(Log) then
        Log.Add('  [.] Ja existe: ' + FilePath);
      Exit;
    end;
    raise Exception.Create('Falha ao criar arquivo com seguranca: ' + FilePath);
  end;

  try
    UTF8Data := Content;
    if Length(UTF8Data) > 0 then
    begin
      Written := fpWrite(Fd, UTF8Data[1], Length(UTF8Data));
      if Written <> Length(UTF8Data) then
        raise Exception.Create('Falha ao gravar arquivo: ' + FilePath);
    end;
    Inc(CreatedCount);
    if Assigned(Log) then
      Log.Add('  [+] Criado: ' + FilePath);
  finally
    fpClose(Fd);
  end;
  {$ENDIF}
end;

function GetDefaultSimpleStages: TStringArray;
begin
  Result := nil;
  SetLength(Result, 3);
  Result[0] := '01_pesquisa';
  Result[1] := '02_roteiro';
  Result[2] := '03_producao';
end;

// =============================================================================
// MODELO 1: SIMPLES (conforme icm-template)
// =============================================================================

function ScaffoldSimpleWorkspace(const BaseDir, ProjectName, Description: string;
  const Stages: TStringArray; Log: TStrings; out FullBasePath: string): Integer;
var
  ClaudeContent, RoutingContent, RoutingTable: string;
  VoiceContent, QualityContent, ConventionsContent, SessionLogContent: string;
  StageContract, RefReadme, GitignoreContent: string;
  InputsPrev, OutputsDesc, StageName, PrevStage, NextStage: string;
  i: Integer;
begin
  Result := 0;

  FullBasePath := ResolveSafeWorkspacePath(BaseDir, ProjectName);

  if Assigned(Log) then
  begin
    Log.Add('Criando workspace ICM (Modelo Simples) em: ' + FullBasePath);
    Log.Add('');
  end;

  // 1. Camada 0: CLAUDE.md
  ClaudeContent := '# CLAUDE.md / AGENTS.md: ' + ProjectName + sLineBreak +
    '*Camada 0: Identidade global do workspace. Carregue sempre este arquivo primeiro.*' + sLineBreak + sLineBreak +
    '## Proposito do Workspace' + sLineBreak +
    Description + sLineBreak + sLineBreak +
    '## Mapa da Estrutura de Pastas' + sLineBreak +
    '```' + sLineBreak +
    ProjectName + '/' + sLineBreak +
    '├── CLAUDE.md                  <- Camada 0: Identidade e regras universais' + sLineBreak +
    '├── CONTEXT.md                 <- Camada 1: Roteamento de etapas' + sLineBreak +
    '├── _config/                   <- Camada 3: A Fabrica (diretrizes permanentes)' + sLineBreak +
    '│   ├── voice.md' + sLineBreak +
    '│   ├── quality_rules.md' + sLineBreak +
    '│   └── conventions.md' + sLineBreak +
    '├── _session-log/              <- Memoria entre sessoes' + sLineBreak +
    '└── stages/' + sLineBreak;

  for i := 0 to Length(Stages) - 1 do
  begin
    ClaudeContent := ClaudeContent +
      '    ├── ' + Stages[i] + '/' + sLineBreak +
      '        ├── CONTEXT.md          <- Camada 2: Contrato da etapa' + sLineBreak +
      '        ├── references/         <- Camada 3: Referencias locais' + sLineBreak +
      '        └── output/             <- Camada 4: Artefatos gerados' + sLineBreak;
  end;

  ClaudeContent := ClaudeContent + '```' + sLineBreak + sLineBreak +
    '## Regras Fundamentais (Sempre Aplicar)' + sLineBreak +
    '- Foco absoluto em gerar valor para o customer em cada etapa.' + sLineBreak +
    '- Termos: sempre use ''customer'' e ''overview'' ao tratar de artefatos de IA.' + sLineBreak +
    '- Toda saida em output/ e um ponto de revisao humana antes da etapa seguinte.' + sLineBreak +
    '- Evite travessoes longos (em dashes); prefira frases diretas e pontuacao limpa.' + sLineBreak;

  CreateICMFile(FullBasePath + PathDelim + 'CLAUDE.md', ClaudeContent, Log, Result);

  // 2. Camada 1: CONTEXT.md
  RoutingTable := '';
  for i := 0 to Length(Stages) - 1 do
    RoutingTable := RoutingTable + '| ' + IntToStr(i + 1) + ' | `' + Stages[i] + '` | Executa a fase de ' + Stages[i] + '. |' + sLineBreak;

  RoutingContent := '# CONTEXT.md: Roteamento de Tarefas do Workspace' + sLineBreak +
    '*Camada 1: Orienta a IA sobre para onde ir com base no objetivo atual.*' + sLineBreak + sLineBreak +
    '## Tabela de Roteamento de Etapas' + sLineBreak +
    '| Passo | Pasta da Etapa | Descricao da Funcao |' + sLineBreak +
    '|---|---|---|' + sLineBreak +
    RoutingTable + sLineBreak +
    '## Instrucoes de Execucao' + sLineBreak +
    '1. Identifique a etapa correspondente ao pedido atual do usuario.' + sLineBreak +
    '2. Navegue ate a pasta respectiva em `stages/<etapa>/` e leia exclusivamente o seu `CONTEXT.md`.' + sLineBreak +
    '3. Carregue unicamente as referencias especificadas pelo contrato da etapa.' + sLineBreak +
    '4. Salve o resultado final na subpasta `output/`.' + sLineBreak;

  CreateICMFile(FullBasePath + PathDelim + 'CONTEXT.md', RoutingContent, Log, Result);

  // 3. Camada 3: _config/
  VoiceContent := '# Diretrizes de Tom de Voz e Comunicacao' + sLineBreak +
    '*Camada 3: Regras estaveis que orientam o estilo em todas as execucoes.*' + sLineBreak + sLineBreak +
    '- Tom: profissional, objetivo, direto e focado em solucao.' + sLineBreak +
    '- Linguagem: clara, livre de jargoes desnecessarios.' + sLineBreak +
    '- Estrutura: priorize listas organizadas, tabelas e topicos escaneaveis.' + sLineBreak +
    '- Perspectiva: sempre enfatize o beneficio tangivel para o customer.' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'voice.md', VoiceContent, Log, Result);

  QualityContent := '# Criterios de Qualidade e Validacao' + sLineBreak +
    '*Camada 3: Restricoes e padroes de excelencia permanentes.*' + sLineBreak + sLineBreak +
    '1. Clareza: cada conclusao deve ser justificada de forma transparente.' + sLineBreak +
    '2. Concisao: elimine palavras vazias e prolixidade.' + sLineBreak +
    '3. Precisao: instrucoes tecnicas devem ser verificaveis e reproduziveis.' + sLineBreak +
    '4. Fidelidade: a etapa deve respeitar integralmente as restricoes da etapa anterior.' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'quality_rules.md', QualityContent, Log, Result);

  ConventionsContent := '# Convencoes Estruturais e Nomenclaturas' + sLineBreak +
    '*Camada 3: Convencoes padronizadas para arquivos e entregas.*' + sLineBreak + sLineBreak +
    '- Arquivos intermediarios: salvos em formato Markdown (.md) ou JSON (.json).' + sLineBreak +
    '- Nomes de arquivos: em letras minusculas com separador sublinhado (ex: draft_v1.md).' + sLineBreak +
    '- Idioma padrao das entregas: conforme especificado no pedido do customer.' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'conventions.md', ConventionsContent, Log, Result);

  // 4. _session-log/
  SessionLogContent := '# Registro de Sessoes (_session-log)' + sLineBreak +
    '*Camada de memoria persistente entre sessoes de trabalho.*' + sLineBreak + sLineBreak +
    'Ao retomar um trabalho anterior:' + sLineBreak +
    '1. Consulte os registros mais recentes desta pasta antes de iniciar a execucao.' + sLineBreak +
    '2. Identifique decisoes previamente acordadas, pendencias e proximos passos.' + sLineBreak + sLineBreak +
    '## Template para Novo Registro (ex: YYYY-MM-DD_topico.md)' + sLineBreak +
    '```markdown' + sLineBreak +
    '# Registro de Sessao: [Nome do Topico]' + sLineBreak +
    'Data: YYYY-MM-DD' + sLineBreak + sLineBreak +
    '## Decisoes Tomadas' + sLineBreak +
    '- Decisao 1...' + sLineBreak + sLineBreak +
    '## Pendencias / Proximos Passos' + sLineBreak +
    '- Proximo passo na etapa X...' + sLineBreak +
    '```' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_session-log' + PathDelim + 'README.md', SessionLogContent, Log, Result);

  // 5. stages/
  for i := 0 to Length(Stages) - 1 do
  begin
    StageName := Stages[i];
    PrevStage := '';
    NextStage := '';
    if i > 0 then PrevStage := Stages[i - 1];
    if i < Length(Stages) - 1 then NextStage := Stages[i + 1];

    if PrevStage <> '' then
      InputsPrev := '- Camada 4 (Trabalho): `../' + PrevStage + '/output/`'
    else
      InputsPrev := '- Camada 4 (Trabalho): Arquivos de briefing fornecidos pelo usuario na pasta local.';

    if NextStage <> '' then
      OutputsDesc := 'O arquivo gerado servira de entrada para `../' + NextStage + '/`'
    else
      OutputsDesc := 'Entrega final do pipeline para o customer.';

    StageContract := '# CONTEXT.md: Contrato da Etapa `' + StageName + '`' + sLineBreak +
      '*Camada 2: Contrato operacional que define inputs, processamento e outputs desta etapa.*' + sLineBreak + sLineBreak +
      '## Inputs (O que carregar)' + sLineBreak +
      InputsPrev + sLineBreak +
      '- Camada 3 (Referencia global): `../../_config/voice.md`' + sLineBreak +
      '- Camada 3 (Referencia global): `../../_config/quality_rules.md`' + sLineBreak +
      '- Camada 3 (Referencia local): `references/` (se houver arquivos de apoio)' + sLineBreak + sLineBreak +
      '## Process (Instrucoes de Processamento)' + sLineBreak +
      '1. Analise o material de entrada indicado na secao Inputs.' + sLineBreak +
      '2. Aplique as regras de qualidade e tom de voz da Camada 3.' + sLineBreak +
      '3. Produza o artefato desta etapa de forma estruturada e objetiva.' + sLineBreak + sLineBreak +
      '## Outputs (O que gerar)' + sLineBreak +
      '- Destino: `output/`' + sLineBreak +
      '- Arquivo esperado: `output/entrega_' + StageName + '.md`' + sLineBreak +
      '- Nota: ' + OutputsDesc + sLineBreak + sLineBreak +
      '## Ponto de Revisao Humana (Review Gate)' + sLineBreak +
      'Antes de avancar para a etapa seguinte, o operador humano deve:' + sLineBreak +
      '1. Abrir e inspecionar o arquivo em `output/`.' + sLineBreak +
      '2. Realizar os ajustes necessarios diretamente no texto.' + sLineBreak +
      '3. Confirmar que a entrega atende aos requisitos de qualidade.' + sLineBreak;

    CreateICMFile(FullBasePath + PathDelim + 'stages' + PathDelim + StageName + PathDelim + 'CONTEXT.md', StageContract, Log, Result);

    RefReadme := '# Referencias Locais: ' + StageName + sLineBreak +
      'Coloque aqui manuais, regras ou modelos de dados que pertencem especificamente a esta etapa.' + sLineBreak;
    CreateICMFile(FullBasePath + PathDelim + 'stages' + PathDelim + StageName + PathDelim + 'references' + PathDelim + 'README.md', RefReadme, Log, Result);

    CreateICMFile(FullBasePath + PathDelim + 'stages' + PathDelim + StageName + PathDelim + 'output' + PathDelim + '.gitkeep', '', Log, Result);
  end;

  // 6. .gitignore
  GitignoreContent := '# Arquivos temporarios do sistema' + sLineBreak +
    '__pycache__/' + sLineBreak +
    '*.pyc' + sLineBreak +
    '.DS_Store' + sLineBreak +
    '*.tmp' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '.gitignore', GitignoreContent, Log, Result);

  if Assigned(Log) then
  begin
    Log.Add('');
    Log.Add('[OK] Workspace ICM Simples ''' + ProjectName + ''' criado com sucesso!');
  end;
end;

// =============================================================================
// MODELO 2: COMPLETO (conforme pmm_folder-main/SKILL.md - 7 perguntas)
// =============================================================================

function ValueOrFallback(const Value, Fallback: string): string;
begin
  if Trim(Value) <> '' then
    Result := Trim(Value)
  else
    Result := Fallback;
end;

function ScaffoldFullWorkspace(const BaseDir, ProjectName: string;
  const Profile: TFullICMProfile; Log: TStrings; out FullBasePath: string): Integer;
var
  Titles, Slugs: TStringArray;
  RoleTxt, AudTxt, TermTxt, GoodTxt, ErrTxt, SrcTxt: string;
  ClaudeContent, ContextContent, VoiceContent, TermContent, AudContent: string;
  SessionLogContent, WsContract, RefReadme, GitignoreContent: string;
  TreeWorkspaces, RoutingRows, IndexRows: string;
  i: Integer;
begin
  Result := 0;

  FullBasePath := ResolveSafeWorkspacePath(BaseDir, ProjectName);

  RoleTxt := ValueOrFallback(Profile.Role, 'Responsavel pelo espaco de trabalho e entregas recorrentes da equipe.');
  AudTxt  := ValueOrFallback(Profile.Audiences, 'Equipes internas, lideranca e customers externos.');
  TermTxt := ValueOrFallback(Profile.Terminology, 'Use sempre "customer" (nunca "cliente") e "overview" para sinteses geradas por IA.');
  GoodTxt := ValueOrFallback(Profile.WhatIsGood, 'Entregas claras, estruturadas, objetivas e orientadas a valor real.');
  ErrTxt  := ValueOrFallback(Profile.CommonAIErrors, 'Evitar jargoes genericos, frases vagas e travessoes longos (em dashes).');
  SrcTxt  := ValueOrFallback(Profile.SourceMaterials, 'Briefings, PRDs, documentos de referencia, notas de reuniao e dados brutos.');

  SplitDeliverables(Profile.Deliverables, Titles, Slugs);

  if Assigned(Log) then
  begin
    Log.Add('Criando workspace ICM (Modelo Completo - SKILL.md) em: ' + FullBasePath);
    Log.Add('');
  end;

  // Monta arvore ASCII e linhas das tabelas de roteamento
  TreeWorkspaces := '';
  RoutingRows := '';
  IndexRows := '';
  for i := 0 to Length(Slugs) - 1 do
  begin
    TreeWorkspaces := TreeWorkspaces +
      '├── ' + Slugs[i] + '/               <- Camada 2 (' + Titles[i] + ')' + sLineBreak +
      '│   ├── CONTEXT.md' + sLineBreak +
      '│   ├── references/            <- Camada 3 (especifico da etapa)' + sLineBreak +
      '│   └── output/                <- Camada 4 (saidas revisaveis)' + sLineBreak;

    RoutingRows := RoutingRows +
      '| Criar ou revisar ' + EscapeMarkdownCell(Titles[i]) + ' | `' + Slugs[i] + '/` | `voice.md`, `terminology.md`, `audiences.md` |' + sLineBreak;

    IndexRows := IndexRows +
      '| `' + Slugs[i] + '/` | ' + EscapeMarkdownCell(Titles[i]) + ' |' + sLineBreak;
  end;

  // 1. Camada 0: CLAUDE.md
  ClaudeContent := '# CLAUDE.md - Espaco de Trabalho: ' + ProjectName + sLineBreak +
    '*Camada 0 - Sempre carregue este arquivo primeiro.*' + sLineBreak + sLineBreak +
    '## Quem Eu Sou' + sLineBreak +
    RoleTxt + sLineBreak + sLineBreak +
    'Publicos atendidos: ' + AudTxt + sLineBreak + sLineBreak +
    '## Mapa do Espaco de Trabalho' + sLineBreak +
    '```' + sLineBreak +
    ProjectName + '/' + sLineBreak +
    '├── CLAUDE.md                  <- Camada 0 (Identidade e regras criticas)' + sLineBreak +
    '├── CONTEXT.md                 <- Camada 1 (Roteador de tarefas)' + sLineBreak +
    '├── _config/                   <- Camada 3 (referencia compartilhada)' + sLineBreak +
    '│   ├── voice.md' + sLineBreak +
    '│   ├── terminology.md' + sLineBreak +
    '│   └── audiences.md' + sLineBreak +
    TreeWorkspaces +
    '└── _session-log/              <- Memoria entre sessoes' + sLineBreak +
    '```' + sLineBreak + sLineBreak +
    '## Como Usar Este Espaco de Trabalho' + sLineBreak +
    '1. Leia este arquivo (`CLAUDE.md`) primeiro - sempre.' + sLineBreak +
    '2. Leia `CONTEXT.md` na raiz para encontrar o espaco de trabalho correto para a tarefa.' + sLineBreak +
    '3. Navegue ate a pasta do espaco de trabalho relevante e leia seu `CONTEXT.md`.' + sLineBreak +
    '4. Carregue apenas os arquivos de `_config/` que esse espaco de trabalho especificar.' + sLineBreak +
    '5. Realize o trabalho e salve a saida na pasta `output/` do respectivo espaco de trabalho.' + sLineBreak + sLineBreak +
    '**Nunca carregue todos os arquivos de `_config/` de uma vez.**' + sLineBreak + sLineBreak +
    '## Regras Criticas (Sempre se Aplicam)' + sLineBreak +
    '- Terminologia obrigatoria/proibida: ' + TermTxt + sLineBreak +
    '- Erros recorrentes da IA a evitar sempre: ' + ErrTxt + sLineBreak +
    '- Toda saida em `output/` e uma superficie de edicao humana antes de seguir adiante.' + sLineBreak + sLineBreak +
    '## Contexto da Funcao e Padrao de Qualidade' + sLineBreak +
    '- O que e considerado "bom": ' + GoodTxt + sLineBreak +
    '- Materiais de origem mais comuns (Camada 4): ' + SrcTxt + sLineBreak;

  CreateICMFile(FullBasePath + PathDelim + 'CLAUDE.md', ClaudeContent, Log, Result);

  // 2. Camada 1: CONTEXT.md (Roteador)
  ContextContent := '# CONTEXT.md - Roteador de Tarefas' + sLineBreak +
    '*Camada 1 - Leia este arquivo apos o CLAUDE.md.*' + sLineBreak + sLineBreak +
    '## Tabela de Roteamento de Tarefas' + sLineBreak +
    '| Tarefa | Espaco de Trabalho | Carregar de `_config/` |' + sLineBreak +
    '|--------|--------------------|------------------------|' + sLineBreak +
    RoutingRows + sLineBreak +
    '## Indice de Arquivos de Referencia (Camada 3)' + sLineBreak +
    '| Arquivo | Contem | Quando carregar |' + sLineBreak +
    '|---------|--------|-----------------|' + sLineBreak +
    '| `_config/voice.md` | Tom, formatacao, padrao de qualidade e exemplos | Qualquer tarefa de redacao |' + sLineBreak +
    '| `_config/terminology.md` | Termos obrigatorios, proibidos e correcoes | Qualquer entrega do dominio |' + sLineBreak +
    '| `_config/audiences.md` | Perfis de publico e adaptacao de tom | Quando a entrega varia por publico |' + sLineBreak + sLineBreak +
    '## Indice de Espacos de Trabalho' + sLineBreak +
    '| Pasta | O que produz |' + sLineBreak +
    '|-------|--------------|' + sLineBreak +
    IndexRows + sLineBreak +
    '## Principio da Edicao na Fonte' + sLineBreak +
    'Se voce corrigir o mesmo erro repetidamente nas saidas, atualize o `CONTEXT.md` da pasta ou os arquivos em `_config/` em vez de corrigir apenas a entrega atual.' + sLineBreak;

  CreateICMFile(FullBasePath + PathDelim + 'CONTEXT.md', ContextContent, Log, Result);

  // 3. Camada 3: _config/voice.md, terminology.md, audiences.md
  VoiceContent := '# voice.md - Tom de Voz e Padrao de Qualidade' + sLineBreak +
    '*Camada 3 - Carregue apenas quando especificado pelo CONTEXT.md da etapa.*' + sLineBreak + sLineBreak +
    '## O que e Considerado "Bom"' + sLineBreak +
    GoodTxt + sLineBreak + sLineBreak +
    '## O que Evitar Sempre (Erros Comuns da IA)' + sLineBreak +
    ErrTxt + sLineBreak + sLineBreak +
    '## Comparativo Bom vs. Ruim' + sLineBreak +
    '| Evite (Ruim) | Prefira (Bom) |' + sLineBreak +
    '|--------------|---------------|' + sLineBreak +
    '| Texto generico, longo e focado em mecanica interna | Linguagem direta, escaneavel e focada em valor concreto |' + sLineBreak +
    '| Misturar varios assuntos sem estrutura clara | Topicos objetivos, tabelas e proximos passos verificaveis |' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'voice.md', VoiceContent, Log, Result);

  TermContent := '# terminology.md - Regras de Terminologia' + sLineBreak +
    '*Camada 3 - Carregue para garantir consistencia de termos da equipe.*' + sLineBreak + sLineBreak +
    '## Regras Declaradas pela Equipe' + sLineBreak +
    TermTxt + sLineBreak + sLineBreak +
    '## Tabela de Termos (Preencha e Expanda com o Tempo)' + sLineBreak +
    '| Termo Proibido / Evitar | Termo Obrigatorio / Preferido | Observacao |' + sLineBreak +
    '|-------------------------|-------------------------------|------------|' + sLineBreak +
    '| (adicione termo) | (adicione substituto) | (contexto de uso) |' + sLineBreak + sLineBreak +
    '## Registro de Correcoes Recorrentes' + sLineBreak +
    '- ' + ErrTxt + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'terminology.md', TermContent, Log, Result);

  AudContent := '# audiences.md - Publicos e Variacoes de Tom' + sLineBreak +
    '*Camada 3 - Carregue quando o conteudo precisar se adaptar ao perfil do leitor.*' + sLineBreak + sLineBreak +
    '## Publicos Mapeados' + sLineBreak +
    AudTxt + sLineBreak + sLineBreak +
    '## Matriz de Adaptacao' + sLineBreak +
    '| Publico | Nivel Tecnico | Foco Principal | Formato Preferido |' + sLineBreak +
    '|---------|---------------|----------------|-------------------|' + sLineBreak +
    '| Lideranca / Executivos | Baixo a medio | Impacto, risco e decisao | Overview curto e direto |' + sLineBreak +
    '| Equipes Internas | Medio | Clareza operacional e proximos passos | Lista ou tabela escaneavel |' + sLineBreak +
    '| Especialistas / Tecnicos | Alto | Precisao e detalhes verificaveis | Especificacao estruturada |' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'audiences.md', AudContent, Log, Result);

  // 4. Camada 2: Pastas de workspace para cada entrega recorrente
  for i := 0 to Length(Slugs) - 1 do
  begin
    WsContract := '# ' + Slugs[i] + '/CONTEXT.md' + sLineBreak +
      '*Camada 2 - Contrato da etapa para: ' + Titles[i] + '.*' + sLineBreak + sLineBreak +
      '## O que Este Espaco de Trabalho Faz' + sLineBreak +
      '- Produz: entregas de **' + Titles[i] + '** alinhadas aos padroes da equipe.' + sLineBreak +
      '- Nao produz: entregas fora deste escopo (consulte o `CONTEXT.md` raiz para outros workspaces).' + sLineBreak + sLineBreak +
      '## Entradas' + sLineBreak + sLineBreak +
      '### Sempre carregar de `_config/`' + sLineBreak +
      '- `../_config/voice.md`' + sLineBreak +
      '- `../_config/terminology.md`' + sLineBreak + sLineBreak +
      '### Carregar quando aplicavel' + sLineBreak +
      '- `../_config/audiences.md` - quando a entrega for direcionada a um publico especifico' + sLineBreak +
      '- `references/` - modelos, exemplos aprovados e checklists proprios desta etapa' + sLineBreak + sLineBreak +
      '### Camada 4 - Entradas de Trabalho (fornecidas por execucao)' + sLineBreak +
      '- ' + SrcTxt + sLineBreak + sLineBreak +
      '## Processo' + sLineBreak + sLineBreak +
      '### Passo 1 - Analisar entradas' + sLineBreak +
      'Leia integralmente o material de origem da Camada 4 e identifique o publico-alvo e o objetivo.' + sLineBreak + sLineBreak +
      '### Passo 2 - Estruturar e redigir' + sLineBreak +
      'Produza o rascunho de **' + Titles[i] + '** aplicando o tom de `voice.md` e as regras de `terminology.md`.' + sLineBreak + sLineBreak +
      '### Passo 3 - Verificacao de qualidade (Review Gate)' + sLineBreak +
      '- Confirme que atende ao padrao de qualidade: ' + GoodTxt + sLineBreak +
      '- Verifique se nenhum erro recorrente ocorreu: ' + ErrTxt + sLineBreak + sLineBreak +
      '## Saidas' + sLineBreak +
      'Escreva o trabalho concluido em `' + Slugs[i] + '/output/`.' + sLineBreak + sLineBreak +
      '| Tipo de saida | Formato do nome do arquivo | Observacoes |' + sLineBreak +
      '|---------------|----------------------------|-------------|' + sLineBreak +
      '| ' + EscapeMarkdownCell(Titles[i]) + ' | `YYYY-MM-DD_' + Slugs[i] + '_v1.md` | Revisao humana obrigatoria antes de finalizar |' + sLineBreak + sLineBreak +
      '## Referencia de Formato' + sLineBreak +
      'Adicione aqui (ou em `references/`) 1 a 2 exemplos reais de entregas aprovadas desta categoria.' + sLineBreak;

    CreateICMFile(FullBasePath + PathDelim + Slugs[i] + PathDelim + 'CONTEXT.md', WsContract, Log, Result);

    RefReadme := '# Referencias Locais: ' + Titles[i] + sLineBreak +
      'Coloque aqui exemplos aprovados, templates e materiais de referencia especificos de `' + Slugs[i] + '`.' + sLineBreak;
    CreateICMFile(FullBasePath + PathDelim + Slugs[i] + PathDelim + 'references' + PathDelim + 'README.md', RefReadme, Log, Result);

    CreateICMFile(FullBasePath + PathDelim + Slugs[i] + PathDelim + 'output' + PathDelim + '.gitkeep', '', Log, Result);
  end;

  // 5. _session-log/
  SessionLogContent := '# Registro de Sessoes (_session-log)' + sLineBreak +
    '*Memoria persistente entre sessoes de trabalho.*' + sLineBreak + sLineBreak +
    'Ao retomar um trabalho anterior, leia o registro mais recente antes de continuar.' + sLineBreak + sLineBreak +
    '## Template (YYYY-MM-DD_topico.md)' + sLineBreak +
    '```markdown' + sLineBreak +
    '# Sessao: [Topico]' + sLineBreak +
    'Data: YYYY-MM-DD' + sLineBreak + sLineBreak +
    '## Decisoes' + sLineBreak +
    '- ...' + sLineBreak + sLineBreak +
    '## Proximos Passos' + sLineBreak +
    '- ...' + sLineBreak +
    '```' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_session-log' + PathDelim + 'README.md', SessionLogContent, Log, Result);

  // 6. .gitignore
  GitignoreContent := '# Arquivos temporarios do sistema' + sLineBreak +
    '__pycache__/' + sLineBreak +
    '*.pyc' + sLineBreak +
    '.DS_Store' + sLineBreak +
    '*.tmp' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '.gitignore', GitignoreContent, Log, Result);

  if Assigned(Log) then
  begin
    Log.Add('');
    Log.Add('[OK] Workspace ICM Completo ''' + ProjectName + ''' criado com sucesso!');
  end;
end;

// =============================================================================
// INTERFACE GRAFICA NATIVA - WINDOWS (Win32 API + SHBrowseForFolderW)
// =============================================================================
{$IFDEF WINDOWS}

const
  ID_RADIO_SIMPLE = 101;
  ID_RADIO_FULL   = 102;
  ID_EDIT_PROJECT = 103;
  ID_EDIT_DIR     = 104;
  ID_BTN_BROWSE   = 105;
  ID_BTN_NEXT     = 106;
  ID_BTN_CANCEL   = 107;

  ID_Q1_ROLE      = 201;
  ID_Q2_DELIV     = 202;
  ID_Q3_AUDIENCE  = 203;
  ID_Q4_TERMS     = 204;
  ID_Q5_GOOD      = 205;
  ID_Q6_ERRORS    = 206;
  ID_Q7_SOURCES   = 207;
  ID_BTN_FINISH   = 208;
  ID_BTN_BACKCANC = 209;

  BIF_RETURNONLYFSDIRS = $0001;
  BIF_EDITBOX          = $0010;
  BIF_NEWDIALOGSTYLE   = $0040;

var
  gRadioSimple, gRadioFull, gEditProject, gEditDir: HWND;
  gChosenMode: Integer = 0; // 1 = Simples, 2 = Completo
  gChosenProjName: string = '';
  gChosenTargetDir: string = '';

  gQ1, gQ2, gQ3, gQ4, gQ5, gQ6, gQ7: HWND;
  gInterviewOK: Boolean = False;
  gFullProfile: TFullICMProfile;

function GetEditTextUTF8(hEdit: HWND): string;
var
  Len: Integer;
  Buf: UnicodeString;
begin
  Len := GetWindowTextLengthW(hEdit);
  if Len <= 0 then
    Exit('');
  SetLength(Buf, Len);
  GetWindowTextW(hEdit, PWideChar(Buf), Len + 1);
  Result := UTF8Encode(Buf);
end;

function SelectDirectoryWindows(OwnerWnd: HWND; const Title: UnicodeString; out SelectedDir: string): Boolean;
var
  bi: TBrowseInfoW;
  pidl: PItemIDList;
  PathBuf: array[0..MAX_PATH] of WideChar;
begin
  Result := False;
  SelectedDir := '';

  FillChar(bi, SizeOf(bi), 0);
  bi.hwndOwner := OwnerWnd;
  bi.lpszTitle := PWideChar(Title);
  bi.ulFlags := BIF_RETURNONLYFSDIRS or BIF_NEWDIALOGSTYLE or BIF_EDITBOX;

  pidl := SHBrowseForFolderW(@bi);
  if pidl <> nil then
  begin
    try
      FillChar(PathBuf, SizeOf(PathBuf), 0);
      if SHGetPathFromIDListW(pidl, @PathBuf[0]) then
      begin
        SelectedDir := UTF8Encode(UnicodeString(PWideChar(@PathBuf[0])));
        Result := True;
      end;
    finally
      CoTaskMemFree(pidl);
    end;
  end;
end;

function SetupWndProc(Wnd: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
var
  ChosenDir, ProjName, TargetDir: string;
begin
  case Msg of
    WM_COMMAND:
      begin
        case LOWORD(wParam) of
          ID_BTN_BROWSE:
            begin
              if SelectDirectoryWindows(Wnd, 'Escolha o diretorio onde criar o Workspace ICM:', ChosenDir) then
                SetWindowTextW(gEditDir, PWideChar(UTF8Decode(ChosenDir)));
              Exit(0);
            end;

          ID_BTN_NEXT:
            begin
              ProjName := Trim(GetEditTextUTF8(gEditProject));
              TargetDir := Trim(GetEditTextUTF8(gEditDir));

              if ProjName = '' then
              begin
                MessageBoxW(Wnd, 'Informe o nome da pasta do projeto ICM.', 'Campo obrigatorio', MB_OK or MB_ICONWARNING);
                SetFocus(gEditProject);
                Exit(0);
              end;

              if TargetDir = '' then
              begin
                MessageBoxW(Wnd, 'Escolha o diretorio de destino clicando em "Procurar...".', 'Campo obrigatorio', MB_OK or MB_ICONWARNING);
                Exit(0);
              end;

              if SendMessageW(gRadioFull, BM_GETCHECK, 0, 0) = BST_CHECKED then
                gChosenMode := 2
              else
                gChosenMode := 1;

              gChosenProjName := ProjName;
              gChosenTargetDir := TargetDir;
              DestroyWindow(Wnd);
              Exit(0);
            end;

          ID_BTN_CANCEL:
            begin
              gChosenMode := 0;
              DestroyWindow(Wnd);
              Exit(0);
            end;
        end;
      end;

    WM_DESTROY:
      begin
        PostQuitMessage(0);
        Exit(0);
      end;
  end;

  Result := DefWindowProcW(Wnd, Msg, wParam, lParam);
end;

function InterviewWndProc(Wnd: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
begin
  case Msg of
    WM_COMMAND:
      begin
        case LOWORD(wParam) of
          ID_BTN_FINISH:
            begin
              gFullProfile.Role            := GetEditTextUTF8(gQ1);
              gFullProfile.Deliverables    := GetEditTextUTF8(gQ2);
              gFullProfile.Audiences       := GetEditTextUTF8(gQ3);
              gFullProfile.Terminology     := GetEditTextUTF8(gQ4);
              gFullProfile.WhatIsGood      := GetEditTextUTF8(gQ5);
              gFullProfile.CommonAIErrors  := GetEditTextUTF8(gQ6);
              gFullProfile.SourceMaterials := GetEditTextUTF8(gQ7);
              gInterviewOK := True;
              DestroyWindow(Wnd);
              Exit(0);
            end;

          ID_BTN_BACKCANC:
            begin
              gInterviewOK := False;
              DestroyWindow(Wnd);
              Exit(0);
            end;
        end;
      end;

    WM_DESTROY:
      begin
        PostQuitMessage(0);
        Exit(0);
      end;
  end;

  Result := DefWindowProcW(Wnd, Msg, wParam, lParam);
end;

function ShowWindowsSetupDialog(const DefaultProjName, DefaultDir: string): Boolean;
const
  CLASS_NAME: UnicodeString = 'ICMSetupWndClass';
var
  wc: TWndClassExW;
  hWndMain, hCtrl: HWND;
  hFont: HGDIOBJ;
  Msg: TMsg;
  WinW, WinH, PosX, PosY: Integer;
begin
  gChosenMode := 0;
  FillChar(wc, SizeOf(wc), 0);
  wc.cbSize := SizeOf(wc);
  wc.style := CS_HREDRAW or CS_VREDRAW;
  wc.lpfnWndProc := @SetupWndProc;
  wc.hInstance := HInstance;
  wc.hIcon := LoadIconW(HInstance, 'MAINICON');
  wc.hIconSm := LoadImageW(HInstance, 'MAINICON', IMAGE_ICON,
    GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_DEFAULTCOLOR);
  wc.hCursor := LoadCursor(0, IDC_ARROW);
  wc.hbrBackground := HBRUSH(COLOR_BTNFACE + 1);
  wc.lpszClassName := PWideChar(CLASS_NAME);
  RegisterClassExW(wc);

  WinW := 580;
  WinH := 305;
  PosX := (GetSystemMetrics(SM_CXSCREEN) - WinW) div 2;
  PosY := (GetSystemMetrics(SM_CYSCREEN) - WinH) div 2;

  hWndMain := CreateWindowExW(0, PWideChar(CLASS_NAME),
    'Gerador de Workspace ICM - Configuracao Inicial',
    WS_OVERLAPPED or WS_CAPTION or WS_SYSMENU or WS_MINIMIZEBOX,
    PosX, PosY, WinW, WinH, 0, 0, HInstance, nil);

  if hWndMain = 0 then Exit(False);
  hFont := GetStockObject(DEFAULT_GUI_FONT);

  hCtrl := CreateWindowExW(0, 'STATIC', '1. Escolha o modelo de estrutura ICM:',
    WS_CHILD or WS_VISIBLE, 20, 16, 520, 20, hWndMain, 0, HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  gRadioSimple := CreateWindowExW(0, 'BUTTON',
    '1 - Modelo Simples (icm-template: 01_pesquisa, 02_roteiro, 03_producao)',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or WS_GROUP or BS_AUTORADIOBUTTON,
    28, 40, 520, 22, hWndMain, HMENU(ID_RADIO_SIMPLE), HInstance, nil);
  SendMessageW(gRadioSimple, WM_SETFONT, WPARAM(hFont), 1);
  SendMessageW(gRadioSimple, BM_SETCHECK, BST_CHECKED, 0);

  gRadioFull := CreateWindowExW(0, 'BUTTON',
    '2 - Modelo Completo (entrevista de 7 perguntas do SKILL.md + pastas sob medida)',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_AUTORADIOBUTTON,
    28, 66, 520, 22, hWndMain, HMENU(ID_RADIO_FULL), HInstance, nil);
  SendMessageW(gRadioFull, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'STATIC', '2. Nome da pasta do projeto ICM:',
    WS_CHILD or WS_VISIBLE, 20, 102, 520, 20, hWndMain, 0, HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  gEditProject := CreateWindowExW(WS_EX_CLIENTEDGE, 'EDIT', PWideChar(UTF8Decode(DefaultProjName)),
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or ES_AUTOHSCROLL,
    20, 124, 525, 25, hWndMain, HMENU(ID_EDIT_PROJECT), HInstance, nil);
  SendMessageW(gEditProject, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'STATIC', '3. Onde criar na arvore de diretorios:',
    WS_CHILD or WS_VISIBLE, 20, 160, 520, 20, hWndMain, 0, HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  gEditDir := CreateWindowExW(WS_EX_CLIENTEDGE, 'EDIT', PWideChar(UTF8Decode(DefaultDir)),
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or ES_AUTOHSCROLL,
    20, 182, 415, 25, hWndMain, HMENU(ID_EDIT_DIR), HInstance, nil);
  SendMessageW(gEditDir, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Procurar...',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_PUSHBUTTON,
    445, 181, 100, 27, hWndMain, HMENU(ID_BTN_BROWSE), HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Continuar / Criar',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_DEFPUSHBUTTON,
    305, 226, 135, 32, hWndMain, HMENU(ID_BTN_NEXT), HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Cancelar',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_PUSHBUTTON,
    450, 226, 95, 32, hWndMain, HMENU(ID_BTN_CANCEL), HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  ShowWindow(hWndMain, SW_SHOW);
  UpdateWindow(hWndMain);

  while GetMessageW(Msg, 0, 0, 0) do
  begin
    if not IsDialogMessageW(hWndMain, Msg) then
    begin
      TranslateMessage(Msg);
      DispatchMessageW(Msg);
    end;
  end;

  Result := (gChosenMode = 1) or (gChosenMode = 2);
end;

function ShowWindowsInterviewDialog: Boolean;
const
  CLASS_NAME: UnicodeString = 'ICMInterviewWndClass';
var
  wc: TWndClassExW;
  hWndMain, hCtrl: HWND;
  hFont: HGDIOBJ;
  Msg: TMsg;
  WinW, WinH, PosX, PosY, Y: Integer;

  function AddField(const LabelTxt, DefaultVal: UnicodeString; CtrlID: Integer): HWND;
  var
    hLbl: HWND;
  begin
    hLbl := CreateWindowExW(0, 'STATIC', PWideChar(LabelTxt),
      WS_CHILD or WS_VISIBLE, 20, Y, 620, 18, hWndMain, 0, HInstance, nil);
    SendMessageW(hLbl, WM_SETFONT, WPARAM(hFont), 1);
    Inc(Y, 20);
    Result := CreateWindowExW(WS_EX_CLIENTEDGE, 'EDIT', PWideChar(DefaultVal),
      WS_CHILD or WS_VISIBLE or WS_TABSTOP or ES_AUTOHSCROLL,
      20, Y, 620, 24, hWndMain, HMENU(CtrlID), HInstance, nil);
    SendMessageW(Result, WM_SETFONT, WPARAM(hFont), 1);
    Inc(Y, 34);
  end;

begin
  gInterviewOK := False;
  FillChar(wc, SizeOf(wc), 0);
  wc.cbSize := SizeOf(wc);
  wc.style := CS_HREDRAW or CS_VREDRAW;
  wc.lpfnWndProc := @InterviewWndProc;
  wc.hInstance := HInstance;
  wc.hIcon := LoadIconW(HInstance, 'MAINICON');
  wc.hIconSm := LoadImageW(HInstance, 'MAINICON', IMAGE_ICON,
    GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_DEFAULTCOLOR);
  wc.hCursor := LoadCursor(0, IDC_ARROW);
  wc.hbrBackground := HBRUSH(COLOR_BTNFACE + 1);
  wc.lpszClassName := PWideChar(CLASS_NAME);
  RegisterClassExW(wc);

  WinW := 675;
  WinH := 485;
  PosX := (GetSystemMetrics(SM_CXSCREEN) - WinW) div 2;
  PosY := (GetSystemMetrics(SM_CYSCREEN) - WinH) div 2;

  hWndMain := CreateWindowExW(0, PWideChar(CLASS_NAME),
    'Modelo Completo ICM - Entrevista de Descoberta (7 Perguntas)',
    WS_OVERLAPPED or WS_CAPTION or WS_SYSMENU or WS_MINIMIZEBOX,
    PosX, PosY, WinW, WinH, 0, 0, HInstance, nil);

  if hWndMain = 0 then Exit(False);
  hFont := GetStockObject(DEFAULT_GUI_FONT);

  Y := 14;
  gQ1 := AddField('1. Qual e a sua funcao? (cargo, responsabilidades, com quem colabora)',
    'Product Marketing Manager (PMM), colabora com Produto, Vendas e CS', ID_Q1_ROLE);
  gQ2 := AddField('2. Quais tipos de trabalho/entregas voce produz? (separe por virgula - viram pastas)',
    'Notas de Lancamento, Decks de Enablement, Preparacao de Eventos, Relatorios', ID_Q2_DELIV);
  gQ3 := AddField('3. Quem sao seus publicos e como o tom muda entre eles?',
    'Vendas e CS (direto e pratico), Lideranca (executivo), Tecnicos (preciso)', ID_Q3_AUDIENCE);
  gQ4 := AddField('4. Quais regras de terminologia sua equipe segue? (termos obrigatorios/proibidos)',
    'Sempre usar customer (nunca cliente) e overview para saidas de IA', ID_Q4_TERMS);
  gQ5 := AddField('5. O que e considerado "bom"? (padrao de qualidade / exemplos)',
    'Linguagem simples, estrutura escaneavel e foco em valor para o customer', ID_Q5_GOOD);
  gQ6 := AddField('6. Quais erros a IA continua cometendo com seu conteudo? (viram Regras Criticas)',
    'Evitar travessoes longos (em dashes), jargao generico e texto prolixo', ID_Q6_ERRORS);
  gQ7 := AddField('7. De quais materiais de origem voce costuma partir? (Camada 4)',
    'PRDs, briefings, notas de reuniao, dados de pesquisa e entregas anteriores', ID_Q7_SOURCES);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Criar Workspace Completo',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_DEFPUSHBUTTON,
    370, Y + 8, 170, 32, hWndMain, HMENU(ID_BTN_FINISH), HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Cancelar',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_PUSHBUTTON,
    550, Y + 8, 90, 32, hWndMain, HMENU(ID_BTN_BACKCANC), HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  ShowWindow(hWndMain, SW_SHOW);
  UpdateWindow(hWndMain);

  while GetMessageW(Msg, 0, 0, 0) do
  begin
    if not IsDialogMessageW(hWndMain, Msg) then
    begin
      TranslateMessage(Msg);
      DispatchMessageW(Msg);
    end;
  end;

  Result := gInterviewOK;
end;

procedure RunWindowsGUI(const DefaultProjName, DefaultDesc, DefaultDir: string);
var
  Log: TStringList;
  FullPath: string;
  CreatedCount: Integer;
  MsgText: UnicodeString;
begin
  CoInitialize(nil);
  try
    if not ShowWindowsSetupDialog(DefaultProjName, DefaultDir) then
      Exit;

    if gChosenMode = 2 then
    begin
      if not ShowWindowsInterviewDialog then
        Exit;
    end;

    Log := TStringList.Create;
    try
      try
        if gChosenMode = 1 then
          CreatedCount := ScaffoldSimpleWorkspace(gChosenTargetDir, gChosenProjName, DefaultDesc, GetDefaultSimpleStages, Log, FullPath)
        else
          CreatedCount := ScaffoldFullWorkspace(gChosenTargetDir, gChosenProjName, gFullProfile, Log, FullPath);

        MsgText := UTF8Decode(
          'Workspace ICM "' + gChosenProjName + '" criado com sucesso!' + sLineBreak + sLineBreak +
          'Local: ' + FullPath + sLineBreak +
          'Arquivos novos criados: ' + IntToStr(CreatedCount)
        );
        MessageBoxW(0, PWideChar(MsgText), 'Workspace ICM Criado', MB_OK or MB_ICONINFORMATION);
      except
        on E: Exception do
        begin
          MsgText := UTF8Decode('Erro ao criar workspace ICM:' + sLineBreak + E.Message);
          MessageBoxW(0, PWideChar(MsgText), 'Erro', MB_OK or MB_ICONERROR);
        end;
      end;
    finally
      Log.Free;
    end;
  finally
    CoUninitialize;
  end;
end;

{$ELSE}
// =============================================================================
// INTERFACE GRAFICA NATIVA - LINUX (Zenity / KDialog + Seletor Nativo do SO)
// =============================================================================

function FindExecutableInPath(const ExeName: string): string;
begin
  Result := ExeSearch(ExeName, GetEnvironmentVariable('PATH'));
end;

function HasGraphicalSession: Boolean;
begin
  Result := (GetEnvironmentVariable('DISPLAY') <> '') or
            (GetEnvironmentVariable('WAYLAND_DISPLAY') <> '');
end;

function RunDialogCommand(const ExePath: string; const Args: array of string; out StdOut: string): Integer;
var
  Proc: TProcess;
  OutStream: TMemoryStream;
  Buf: array[0..1023] of Byte;
  BytesRead: LongInt;
  i: Integer;
  S: AnsiString;
begin
  StdOut := '';
  Result := -1;

  Proc := TProcess.Create(nil);
  OutStream := TMemoryStream.Create;
  try
    Proc.Executable := ExePath;
    for i := Low(Args) to High(Args) do
      Proc.Parameters.Add(Args[i]);
    Proc.Options := [poUsePipes];
    Proc.Execute;

    while Proc.Running or (Proc.Output.NumBytesAvailable > 0) do
    begin
      if Proc.Output.NumBytesAvailable > 0 then
      begin
        BytesRead := Proc.Output.Read(Buf, SizeOf(Buf));
        if BytesRead > 0 then
          OutStream.WriteBuffer(Buf, BytesRead);
      end
      else
        Sleep(15);
    end;

    Proc.WaitOnExit;
    Result := Proc.ExitStatus;

    if OutStream.Size > 0 then
    begin
      SetLength(S, OutStream.Size);
      OutStream.Position := 0;
      OutStream.ReadBuffer(S[1], OutStream.Size);
      StdOut := Trim(string(S));
    end;
  finally
    OutStream.Free;
    Proc.Free;
  end;
end;

procedure ParseDelimitedFields(const Line: string; Delim: Char; out Fields: TStringArray);
var
  Parts: TStringList;
  i: Integer;
begin
  Parts := TStringList.Create;
  try
    Parts.Delimiter := Delim;
    Parts.StrictDelimiter := True;
    Parts.DelimitedText := Line;
    SetLength(Fields, Parts.Count);
    for i := 0 to Parts.Count - 1 do
      Fields[i] := Trim(Parts[i]);
  finally
    Parts.Free;
  end;
end;

function GetFieldSafe(const Fields: TStringArray; Index: Integer): string;
begin
  if (Index >= 0) and (Index < Length(Fields)) then
    Result := Fields[Index]
  else
    Result := '';
end;

procedure RunLinuxGUI(const DefaultProjName, DefaultDesc, DefaultDir: string);
var
  ZenityPath, KDialogPath: string;
  ModeChoice, ProjName, TargetDir, FullPath, OutText, MsgText: string;
  ExitCode, CreatedCount, ModeNum: Integer;
  Fields: TStringArray;
  Profile: TFullICMProfile;
  Log: TStringList;
begin
  ZenityPath := FindExecutableInPath('zenity');
  KDialogPath := FindExecutableInPath('kdialog');
  Profile := Default(TFullICMProfile);

  // 1. ZENITY (GTK / GNOME / XFCE / Cinnamon / XDG Portal)
  if HasGraphicalSession and (ZenityPath <> '') then
  begin
    // Passo 1: Escolher 1-Modelo Simples ou 2-Modelo Completo
    ExitCode := RunDialogCommand(ZenityPath, [
      '--list',
      '--radiolist',
      '--title=Gerador de Workspace ICM',
      '--text=Qual modelo de estrutura ICM voce deseja criar?',
      '--column=Sel',
      '--column=Opcao',
      '--column=Descricao',
      'TRUE',  '1', 'Modelo Simples (icm-template: 01_pesquisa, 02_roteiro, 03_producao)',
      'FALSE', '2', 'Modelo Completo (7 perguntas do SKILL.md + pastas sob medida)',
      '--width=660',
      '--height=260'
    ], OutText);

    if ExitCode <> 0 then Exit;
    if Trim(OutText) = '2' then ModeNum := 2 else ModeNum := 1;

    // Passo 2: Nome da pasta
    ExitCode := RunDialogCommand(ZenityPath, [
      '--entry',
      '--title=Gerador de Workspace ICM',
      '--text=Informe o nome da pasta do projeto ICM:',
      '--entry-text=' + DefaultProjName,
      '--width=460'
    ], OutText);

    if ExitCode <> 0 then Exit;
    ProjName := Trim(OutText);
    if ProjName = '' then ProjName := DefaultProjName;

    // Passo 3: Seletor de diretorios nativo do SO (via mouse)
    ExitCode := RunDialogCommand(ZenityPath, [
      '--file-selection',
      '--directory',
      '--title=Escolha onde criar a pasta "' + ProjName + '" na arvore de diretorios',
      '--filename=' + IncludeTrailingPathDelimiter(DefaultDir)
    ], OutText);

    if ExitCode <> 0 then Exit;
    TargetDir := Trim(OutText);
    if TargetDir = '' then Exit;

    // Passo 4 (apenas Modelo Completo): 7 perguntas do SKILL.md
    if ModeNum = 2 then
    begin
      ExitCode := RunDialogCommand(ZenityPath, [
        '--forms',
        '--title=Modelo Completo ICM - Entrevista de Descoberta (SKILL.md)',
        '--text=Responda as 7 perguntas para personalizar seu workspace ICM (deixe em branco para usar o padrao):',
        '--separator=' + #31,
        '--width=680',
        '--add-entry=1. Sua funcao (cargo, responsabilidades, colaboradores)',
        '--add-entry=2. Entregas recorrentes (separe por virgula - viram pastas)',
        '--add-entry=3. Quem sao seus publicos e como o tom muda?',
        '--add-entry=4. Regras de terminologia (termos obrigatorios/proibidos)',
        '--add-entry=5. O que e considerado "bom"? (exemplos/padroes)',
        '--add-entry=6. Erros recorrentes da IA a evitar (Regras Criticas)',
        '--add-entry=7. Materiais de origem comuns (PRDs, briefings, dados)'
      ], OutText);

      if ExitCode <> 0 then Exit;

      ParseDelimitedFields(OutText, #31, Fields);
      Profile.Role            := GetFieldSafe(Fields, 0);
      Profile.Deliverables    := GetFieldSafe(Fields, 1);
      Profile.Audiences       := GetFieldSafe(Fields, 2);
      Profile.Terminology     := GetFieldSafe(Fields, 3);
      Profile.WhatIsGood      := GetFieldSafe(Fields, 4);
      Profile.CommonAIErrors  := GetFieldSafe(Fields, 5);
      Profile.SourceMaterials := GetFieldSafe(Fields, 6);
    end;

    Log := TStringList.Create;
    try
      try
        if ModeNum = 1 then
          CreatedCount := ScaffoldSimpleWorkspace(TargetDir, ProjName, DefaultDesc, GetDefaultSimpleStages, Log, FullPath)
        else
          CreatedCount := ScaffoldFullWorkspace(TargetDir, ProjName, Profile, Log, FullPath);

        MsgText := 'Workspace ICM "' + ProjName + '" criado com sucesso!' + LineEnding + LineEnding +
          'Modelo: ' + IntToStr(ModeNum) + LineEnding +
          'Local: ' + FullPath + LineEnding +
          'Arquivos novos criados: ' + IntToStr(CreatedCount);
        RunDialogCommand(ZenityPath, [
          '--info',
          '--no-markup',
          '--title=Workspace ICM Criado',
          '--width=520',
          '--text=' + MsgText
        ], OutText);
      except
        on E: Exception do
          RunDialogCommand(ZenityPath, [
            '--error',
            '--no-markup',
            '--title=Erro ao Criar Workspace ICM',
            '--width=460',
            '--text=Ocorreu um erro: ' + E.Message
          ], OutText);
      end;
    finally
      Log.Free;
    end;
    Exit;
  end;

  // 2. KDIALOG (KDE Plasma / Qt)
  if HasGraphicalSession and (KDialogPath <> '') then
  begin
    ExitCode := RunDialogCommand(KDialogPath, [
      '--title', 'Gerador de Workspace ICM',
      '--radiolist', 'Qual modelo de estrutura ICM voce deseja criar?',
      '1', 'Modelo Simples (icm-template: pesquisa, roteiro, producao)', 'on',
      '2', 'Modelo Completo (7 perguntas do SKILL.md + pastas sob medida)', 'off'
    ], OutText);
    if ExitCode <> 0 then Exit;
    if Trim(OutText) = '2' then ModeNum := 2 else ModeNum := 1;

    ExitCode := RunDialogCommand(KDialogPath, [
      '--title', 'Gerador de Workspace ICM',
      '--inputbox', 'Informe o nome da pasta do projeto ICM:', DefaultProjName
    ], OutText);
    if ExitCode <> 0 then Exit;
    ProjName := Trim(OutText);
    if ProjName = '' then ProjName := DefaultProjName;

    ExitCode := RunDialogCommand(KDialogPath, [
      '--title', 'Escolha onde criar a pasta do Workspace ICM',
      '--getexistingdirectory', DefaultDir
    ], OutText);
    if ExitCode <> 0 then Exit;
    TargetDir := Trim(OutText);
    if TargetDir = '' then Exit;

    if ModeNum = 2 then
    begin
      if RunDialogCommand(KDialogPath, ['--title', 'Pergunta 1/7', '--inputbox', '1. Qual e a sua funcao? (cargo, responsabilidades, colaboradores)', ''], Profile.Role) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Pergunta 2/7', '--inputbox', '2. Quais tipos de trabalho voce produz? (separe por virgula)', 'Notas de Lancamento, Documentacao, Relatorios, Eventos'], Profile.Deliverables) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Pergunta 3/7', '--inputbox', '3. Quem sao seus publicos e como o tom muda?', ''], Profile.Audiences) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Pergunta 4/7', '--inputbox', '4. Quais regras de terminologia sua equipe segue?', ''], Profile.Terminology) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Pergunta 5/7', '--inputbox', '5. O que e considerado "bom"? (exemplos/padroes)', ''], Profile.WhatIsGood) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Pergunta 6/7', '--inputbox', '6. Quais erros a IA continua cometendo com seu conteudo?', ''], Profile.CommonAIErrors) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Pergunta 7/7', '--inputbox', '7. De quais materiais de origem voce costuma partir?', ''], Profile.SourceMaterials) <> 0 then Exit;
    end;

    Log := TStringList.Create;
    try
      try
        if ModeNum = 1 then
          CreatedCount := ScaffoldSimpleWorkspace(TargetDir, ProjName, DefaultDesc, GetDefaultSimpleStages, Log, FullPath)
        else
          CreatedCount := ScaffoldFullWorkspace(TargetDir, ProjName, Profile, Log, FullPath);

        MsgText := 'Workspace ICM "' + ProjName + '" criado com sucesso!' + LineEnding + LineEnding +
          'Local: ' + FullPath + LineEnding +
          'Arquivos novos criados: ' + IntToStr(CreatedCount);
        RunDialogCommand(KDialogPath, ['--title', 'Workspace ICM Criado', '--msgbox', MsgText], OutText);
      except
        on E: Exception do
          RunDialogCommand(KDialogPath, ['--title', 'Erro', '--error', 'Ocorreu um erro: ' + E.Message], OutText);
      end;
    finally
      Log.Free;
    end;
    Exit;
  end;

  // 3. Fallback interativo em terminal (SSH / headless)
  WriteLn('=== Gerador de Workspace ICM (Modo Terminal) ===');
  WriteLn('1 - Modelo Simples (icm-template)');
  WriteLn('2 - Modelo Completo (7 perguntas do SKILL.md)');
  Write('Escolha o modelo [1]: ');
  ReadLn(ModeChoice);
  if Trim(ModeChoice) = '2' then ModeNum := 2 else ModeNum := 1;

  Write('Nome da pasta do projeto [' + DefaultProjName + ']: ');
  ReadLn(ProjName);
  ProjName := Trim(ProjName);
  if ProjName = '' then ProjName := DefaultProjName;

  Write('Diretorio de destino [' + DefaultDir + ']: ');
  ReadLn(TargetDir);
  TargetDir := Trim(TargetDir);
  if TargetDir = '' then TargetDir := DefaultDir;

  if ModeNum = 2 then
  begin
    WriteLn('');
    WriteLn('--- Entrevista de Descoberta (7 Perguntas do SKILL.md) ---');
    Write('1. Qual e a sua funcao? '); ReadLn(Profile.Role);
    Write('2. Quais entregas recorrentes voce produz (separe por virgula)? '); ReadLn(Profile.Deliverables);
    Write('3. Quem sao seus publicos e como o tom muda? '); ReadLn(Profile.Audiences);
    Write('4. Quais regras de terminologia sua equipe segue? '); ReadLn(Profile.Terminology);
    Write('5. O que e considerado "bom"? '); ReadLn(Profile.WhatIsGood);
    Write('6. Quais erros a IA continua cometendo com seu conteudo? '); ReadLn(Profile.CommonAIErrors);
    Write('7. De quais materiais de origem voce costuma partir? '); ReadLn(Profile.SourceMaterials);
  end;

  Log := TStringList.Create;
  try
    if ModeNum = 1 then
      ScaffoldSimpleWorkspace(TargetDir, ProjName, DefaultDesc, GetDefaultSimpleStages, Log, FullPath)
    else
      ScaffoldFullWorkspace(TargetDir, ProjName, Profile, Log, FullPath);
    WriteLn('');
    WriteLn(Log.Text);
  finally
    Log.Free;
  end;
end;

{$ENDIF}

// =============================================================================
// Bloco Principal de Execucao
// =============================================================================
var
  ProjName, ProjDesc, TargetDir, FullPath: string;
  Log: TStringList;
begin
  ProjName := 'novo_projeto_icm';
  ProjDesc := 'Workspace operacional estruturado para execucao sequencial com supervisao humana.';
  TargetDir := GetCurrentDir;

  // Modo CLI direto (compativel com scripts: icmCreatePt <nome> <dir>)
  if ParamCount >= 2 then
  begin
    ProjName := ParamStr(1);
    TargetDir := ParamStr(2);
    Log := TStringList.Create;
    try
      try
        ScaffoldSimpleWorkspace(TargetDir, ProjName, ProjDesc, GetDefaultSimpleStages, Log, FullPath);
        {$IFNDEF WINDOWS}
        WriteLn(Log.Text);
        {$ENDIF}
      except
        on E: Exception do
        begin
          {$IFNDEF WINDOWS}
          WriteLn(StdErr, '[ERRO] ', E.Message);
          {$ENDIF}
          Halt(1);
        end;
      end;
    finally
      Log.Free;
    end;
    Exit;
  end;

  if ParamCount = 1 then
  begin
    try
      ProjName := ValidateProjectName(ParamStr(1));
    except
      ProjName := 'novo_projeto_icm';
    end;
  end;

  {$IFDEF WINDOWS}
  RunWindowsGUI(ProjName, ProjDesc, TargetDir);
  {$ELSE}
  RunLinuxGUI(ProjName, ProjDesc, TargetDir);
  {$ENDIF}
end.
