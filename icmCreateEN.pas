// =============================================================================
// Interpretable Context Methodology (ICM) Workspace Generator
// Language: Free Pascal / Object Pascal (Linux and Windows with native GUI)
//
// Compilation with Free Pascal (FPC):
//   Linux:   fpc icmCreateEN.pas
//   Windows: fpc icmCreateEN.pas
//
// Workflow:
//   1. Asks the user to choose between:
//        1 - Simple Model (standard icm-template structure)
//        2 - Full Model (7-question discovery interview from SKILL.md)
//   2. Prompts for the folder name and opens the native OS directory picker
//      so the user can choose where to create the structure.
//   3. If Full Model is selected, collects the 7 discovery questions from
//      SKILL.md and generates a tailored full ICM workspace.
// =============================================================================

program icmCreateEN;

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
    Role: string;            // 1. What is your role?
    Deliverables: string;    // 2. What types of work do you produce?
    Audiences: string;       // 3. Who are your audiences and how does tone shift?
    Terminology: string;     // 4. What terminology rules does your team follow?
    WhatIsGood: string;      // 5. What does "good" look like?
    CommonAIErrors: string;  // 6. What mistakes does AI keep making?
    SourceMaterials: string; // 7. What source materials do you start from?
  end;

// =============================================================================
// Text and File Utilities
// =============================================================================

function SlugifyFolderName(const RawName: string): string;
var
  S: string;
  i: Integer;
  c: Char;
  LastDash: Boolean;
begin
  S := Trim(RawName);
  // Common UTF-8 diacritic replacements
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
    Titles[0] := 'Research and Analysis';   Slugs[0] := 'research-and-analysis';
    Titles[1] := 'Documentation';           Slugs[1] := 'documentation';
    Titles[2] := 'Internal Communications'; Slugs[2] := 'internal-communications';
    Titles[3] := 'Executive Deliverables';  Slugs[3] := 'executive-deliverables';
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
    raise Exception.Create('Invalid project folder name: "' + RawName + '".');

  if Result[1] = '-' then
    raise Exception.Create('Project folder name cannot start with "-": "' + RawName + '".');

  for i := 1 to Length(Result) do
  begin
    c := Result[i];
    if (Ord(c) < 32) or (c = '/') or (c = '\') or (c = ':') or
       (c = '*') or (c = '?') or (c = '"') or (c = '<') or (c = '>') or (c = '|') then
      raise Exception.Create('Project folder name contains forbidden characters: "' + RawName + '".');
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
    raise Exception.Create('Target path escapes the selected base directory.');
  {$ELSE}
  if Copy(CandidateAbs, 1, Length(BasePrefix)) <> BasePrefix then
    raise Exception.Create('Target path escapes the selected base directory.');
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
      Log.Add('  [.] Already exists: ' + FilePath);
    Exit;
  end;

  hFile := CreateFileW(PWideChar(WidePath), GENERIC_WRITE, 0, nil, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, 0);
  if hFile = INVALID_HANDLE_VALUE then
  begin
    if GetLastError = ERROR_FILE_EXISTS then
    begin
      if Assigned(Log) then
        Log.Add('  [.] Already exists: ' + FilePath);
      Exit;
    end;
    raise Exception.Create('Failed to create file: ' + FilePath);
  end;

  try
    UTF8Data := Content;
    if Length(UTF8Data) > 0 then
    begin
      BytesWritten := 0;
      if (not WriteFile(hFile, UTF8Data[1], DWORD(Length(UTF8Data)), BytesWritten, nil)) or
         (BytesWritten <> DWORD(Length(UTF8Data))) then
        raise Exception.Create('Failed to write file: ' + FilePath);
    end;
    Inc(CreatedCount);
    if Assigned(Log) then
      Log.Add('  [+] Created: ' + FilePath);
  finally
    CloseHandle(hFile);
  end;
  {$ELSE}
  if fpLStat(FilePath, StatBuf) = 0 then
  begin
    if Assigned(Log) then
    begin
      if fpS_ISLNK(StatBuf.st_mode) then
        Log.Add('  [!] Skipped symlink: ' + FilePath)
      else
        Log.Add('  [.] Already exists: ' + FilePath);
    end;
    Exit;
  end;

  Fd := fpOpen(FilePath, O_WrOnly or O_Creat or O_Excl or O_NoFollow, &644);
  if Fd < 0 then
  begin
    if fpGetErrno = ESysEEXIST then
    begin
      if Assigned(Log) then
        Log.Add('  [.] Already exists: ' + FilePath);
      Exit;
    end;
    raise Exception.Create('Failed to create file securely: ' + FilePath);
  end;

  try
    UTF8Data := Content;
    if Length(UTF8Data) > 0 then
    begin
      Written := fpWrite(Fd, UTF8Data[1], Length(UTF8Data));
      if Written <> Length(UTF8Data) then
        raise Exception.Create('Failed to write file: ' + FilePath);
    end;
    Inc(CreatedCount);
    if Assigned(Log) then
      Log.Add('  [+] Created: ' + FilePath);
  finally
    fpClose(Fd);
  end;
  {$ENDIF}
end;

function GetDefaultSimpleStages: TStringArray;
begin
  Result := nil;
  SetLength(Result, 3);
  Result[0] := '01_research';
  Result[1] := '02_outline';
  Result[2] := '03_production';
end;

// =============================================================================
// MODEL 1: SIMPLE (standard icm-template)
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
    Log.Add('Creating ICM workspace (Simple Model) at: ' + FullBasePath);
    Log.Add('');
  end;

  // 1. Layer 0: CLAUDE.md
  ClaudeContent := '# CLAUDE.md / AGENTS.md: ' + ProjectName + sLineBreak +
    '*Layer 0: Global workspace identity. Always load this file first.*' + sLineBreak + sLineBreak +
    '## Workspace Purpose' + sLineBreak +
    Description + sLineBreak + sLineBreak +
    '## Folder Structure Map' + sLineBreak +
    '```' + sLineBreak +
    ProjectName + '/' + sLineBreak +
    '├── CLAUDE.md                  <- Layer 0: Identity and universal rules' + sLineBreak +
    '├── CONTEXT.md                 <- Layer 1: Stage routing' + sLineBreak +
    '├── _config/                   <- Layer 3: The Factory (permanent guidelines)' + sLineBreak +
    '│   ├── voice.md' + sLineBreak +
    '│   ├── quality_rules.md' + sLineBreak +
    '│   └── conventions.md' + sLineBreak +
    '├── _session-log/              <- Cross-session memory' + sLineBreak +
    '└── stages/' + sLineBreak;

  for i := 0 to Length(Stages) - 1 do
  begin
    ClaudeContent := ClaudeContent +
      '    ├── ' + Stages[i] + '/' + sLineBreak +
      '        ├── CONTEXT.md          <- Layer 2: Stage contract' + sLineBreak +
      '        ├── references/         <- Layer 3: Local references' + sLineBreak +
      '        └── output/             <- Layer 4: Generated artifacts' + sLineBreak;
  end;

  ClaudeContent := ClaudeContent + '```' + sLineBreak + sLineBreak +
    '## Fundamental Rules (Always Apply)' + sLineBreak +
    '- Maintain absolute focus on delivering tangible value to the customer at every stage.' + sLineBreak +
    '- Terminology: always use ''customer'' and ''overview'' when referring to AI-generated artifacts.' + sLineBreak +
    '- Every output in output/ is a human review checkpoint before moving to the next stage.' + sLineBreak +
    '- Avoid em dashes; prefer direct sentences and clean punctuation.' + sLineBreak;

  CreateICMFile(FullBasePath + PathDelim + 'CLAUDE.md', ClaudeContent, Log, Result);

  // 2. Layer 1: CONTEXT.md
  RoutingTable := '';
  for i := 0 to Length(Stages) - 1 do
    RoutingTable := RoutingTable + '| ' + IntToStr(i + 1) + ' | `' + Stages[i] + '` | Executes the ' + Stages[i] + ' phase. |' + sLineBreak;

  RoutingContent := '# CONTEXT.md: Workspace Task Routing' + sLineBreak +
    '*Layer 1: Guides the AI on where to navigate based on the current objective.*' + sLineBreak + sLineBreak +
    '## Stage Routing Table' + sLineBreak +
    '| Step | Stage Folder | Role Description |' + sLineBreak +
    '|---|---|---|' + sLineBreak +
    RoutingTable + sLineBreak +
    '## Execution Instructions' + sLineBreak +
    '1. Identify the stage that corresponds to the user''s current request.' + sLineBreak +
    '2. Navigate to the corresponding folder in `stages/<stage>/` and read its `CONTEXT.md` exclusively.' + sLineBreak +
    '3. Load only the references specified by that stage''s contract.' + sLineBreak +
    '4. Save the final result in the `output/` subfolder.' + sLineBreak;

  CreateICMFile(FullBasePath + PathDelim + 'CONTEXT.md', RoutingContent, Log, Result);

  // 3. Layer 3: _config/
  VoiceContent := '# Voice and Communication Guidelines' + sLineBreak +
    '*Layer 3: Stable rules that guide style across all executions.*' + sLineBreak + sLineBreak +
    '- Tone: professional, objective, direct, and solution-oriented.' + sLineBreak +
    '- Language: clear and free of unnecessary jargon.' + sLineBreak +
    '- Structure: prioritize organized lists, tables, and scannable headings.' + sLineBreak +
    '- Perspective: always highlight tangible benefits for the customer.' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'voice.md', VoiceContent, Log, Result);

  QualityContent := '# Quality and Validation Criteria' + sLineBreak +
    '*Layer 3: Permanent constraints and excellence standards.*' + sLineBreak + sLineBreak +
    '1. Clarity: every conclusion must be transparently justified.' + sLineBreak +
    '2. Conciseness: eliminate filler words and verbosity.' + sLineBreak +
    '3. Precision: technical instructions must be verifiable and reproducible.' + sLineBreak +
    '4. Fidelity: each stage must strictly respect the constraints of the previous stage.' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'quality_rules.md', QualityContent, Log, Result);

  ConventionsContent := '# Structural and Naming Conventions' + sLineBreak +
    '*Layer 3: Standardized conventions for files and deliverables.*' + sLineBreak + sLineBreak +
    '- Intermediate files: saved in Markdown (.md) or JSON (.json) format.' + sLineBreak +
    '- File names: lowercase with underscores as separators (e.g., draft_v1.md).' + sLineBreak +
    '- Default deliverable language: as specified in the customer request.' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'conventions.md', ConventionsContent, Log, Result);

  // 4. _session-log/
  SessionLogContent := '# Session Log (_session-log)' + sLineBreak +
    '*Persistent memory layer across work sessions.*' + sLineBreak + sLineBreak +
    'When resuming previous work:' + sLineBreak +
    '1. Review the most recent log entries in this folder before starting execution.' + sLineBreak +
    '2. Identify previously agreed decisions, open items, and next steps.' + sLineBreak + sLineBreak +
    '## New Entry Template (e.g., YYYY-MM-DD_topic.md)' + sLineBreak +
    '```markdown' + sLineBreak +
    '# Session Log: [Topic Name]' + sLineBreak +
    'Date: YYYY-MM-DD' + sLineBreak + sLineBreak +
    '## Decisions Made' + sLineBreak +
    '- Decision 1...' + sLineBreak + sLineBreak +
    '## Open Items / Next Steps' + sLineBreak +
    '- Next step in stage X...' + sLineBreak +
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
      InputsPrev := '- Layer 4 (Working): `../' + PrevStage + '/output/`'
    else
      InputsPrev := '- Layer 4 (Working): Briefing files provided by the user in the local folder.';

    if NextStage <> '' then
      OutputsDesc := 'The generated file will serve as input for `../' + NextStage + '/`'
    else
      OutputsDesc := 'Final pipeline deliverable for the customer.';

    StageContract := '# CONTEXT.md: Stage Contract for `' + StageName + '`' + sLineBreak +
      '*Layer 2: Operational contract defining inputs, processing, and outputs for this stage.*' + sLineBreak + sLineBreak +
      '## Inputs (What to Load)' + sLineBreak +
      InputsPrev + sLineBreak +
      '- Layer 3 (Global reference): `../../_config/voice.md`' + sLineBreak +
      '- Layer 3 (Global reference): `../../_config/quality_rules.md`' + sLineBreak +
      '- Layer 3 (Local reference): `references/` (if supporting files exist)' + sLineBreak + sLineBreak +
      '## Process (Execution Instructions)' + sLineBreak +
      '1. Analyze the input material listed in the Inputs section.' + sLineBreak +
      '2. Apply the Layer 3 quality and voice guidelines.' + sLineBreak +
      '3. Produce this stage''s artifact in a structured, objective manner.' + sLineBreak + sLineBreak +
      '## Outputs (What to Produce)' + sLineBreak +
      '- Destination: `output/`' + sLineBreak +
      '- Expected file: `output/deliverable_' + StageName + '.md`' + sLineBreak +
      '- Note: ' + OutputsDesc + sLineBreak + sLineBreak +
      '## Human Review Gate' + sLineBreak +
      'Before advancing to the next stage, the human operator must:' + sLineBreak +
      '1. Open and inspect the file in `output/`.' + sLineBreak +
      '2. Make any necessary edits directly in the text.' + sLineBreak +
      '3. Confirm that the deliverable meets all quality standards.' + sLineBreak;

    CreateICMFile(FullBasePath + PathDelim + 'stages' + PathDelim + StageName + PathDelim + 'CONTEXT.md', StageContract, Log, Result);

    RefReadme := '# Local References: ' + StageName + sLineBreak +
      'Place manuals, rules, or data templates that belong specifically to this stage here.' + sLineBreak;
    CreateICMFile(FullBasePath + PathDelim + 'stages' + PathDelim + StageName + PathDelim + 'references' + PathDelim + 'README.md', RefReadme, Log, Result);

    CreateICMFile(FullBasePath + PathDelim + 'stages' + PathDelim + StageName + PathDelim + 'output' + PathDelim + '.gitkeep', '', Log, Result);
  end;

  // 6. .gitignore
  GitignoreContent := '# System temporary files' + sLineBreak +
    '__pycache__/' + sLineBreak +
    '*.pyc' + sLineBreak +
    '.DS_Store' + sLineBreak +
    '*.tmp' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '.gitignore', GitignoreContent, Log, Result);

  if Assigned(Log) then
  begin
    Log.Add('');
    Log.Add('[OK] Simple ICM Workspace ''' + ProjectName + ''' created successfully!');
  end;
end;

// =============================================================================
// MODEL 2: FULL (based on SKILL.md 7-question discovery interview)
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

  RoleTxt := ValueOrFallback(Profile.Role, 'Owner of the workspace and recurring team deliverables.');
  AudTxt  := ValueOrFallback(Profile.Audiences, 'Internal teams, leadership, and external customers.');
  TermTxt := ValueOrFallback(Profile.Terminology, 'Always use "customer" (never "client") and "overview" for AI-generated summaries.');
  GoodTxt := ValueOrFallback(Profile.WhatIsGood, 'Clear, structured, objective deliverables focused on real value.');
  ErrTxt  := ValueOrFallback(Profile.CommonAIErrors, 'Avoid generic jargon, vague phrasing, and em dashes.');
  SrcTxt  := ValueOrFallback(Profile.SourceMaterials, 'Briefs, PRDs, reference documents, meeting notes, and raw data.');

  SplitDeliverables(Profile.Deliverables, Titles, Slugs);

  if Assigned(Log) then
  begin
    Log.Add('Creating ICM workspace (Full Model - SKILL.md) at: ' + FullBasePath);
    Log.Add('');
  end;

  // Build ASCII tree and routing table rows
  TreeWorkspaces := '';
  RoutingRows := '';
  IndexRows := '';
  for i := 0 to Length(Slugs) - 1 do
  begin
    TreeWorkspaces := TreeWorkspaces +
      '├── ' + Slugs[i] + '/               <- Layer 2 (' + Titles[i] + ')' + sLineBreak +
      '│   ├── CONTEXT.md' + sLineBreak +
      '│   ├── references/            <- Layer 3 (stage-specific)' + sLineBreak +
      '│   └── output/                <- Layer 4 (reviewable outputs)' + sLineBreak;

    RoutingRows := RoutingRows +
      '| Create or review ' + EscapeMarkdownCell(Titles[i]) + ' | `' + Slugs[i] + '/` | `voice.md`, `terminology.md`, `audiences.md` |' + sLineBreak;

    IndexRows := IndexRows +
      '| `' + Slugs[i] + '/` | ' + EscapeMarkdownCell(Titles[i]) + ' |' + sLineBreak;
  end;

  // 1. Layer 0: CLAUDE.md
  ClaudeContent := '# CLAUDE.md - Workspace: ' + ProjectName + sLineBreak +
    '*Layer 0 - Always load this file first.*' + sLineBreak + sLineBreak +
    '## Who I Am' + sLineBreak +
    RoleTxt + sLineBreak + sLineBreak +
    'Target audiences: ' + AudTxt + sLineBreak + sLineBreak +
    '## Workspace Map' + sLineBreak +
    '```' + sLineBreak +
    ProjectName + '/' + sLineBreak +
    '├── CLAUDE.md                  <- Layer 0 (Identity and critical rules)' + sLineBreak +
    '├── CONTEXT.md                 <- Layer 1 (Task router)' + sLineBreak +
    '├── _config/                   <- Layer 3 (shared reference)' + sLineBreak +
    '│   ├── voice.md' + sLineBreak +
    '│   ├── terminology.md' + sLineBreak +
    '│   └── audiences.md' + sLineBreak +
    TreeWorkspaces +
    '└── _session-log/              <- Cross-session memory' + sLineBreak +
    '```' + sLineBreak + sLineBreak +
    '## How to Use This Workspace' + sLineBreak +
    '1. Read this file (`CLAUDE.md`) first - always.' + sLineBreak +
    '2. Read `CONTEXT.md` at the root to find the right workspace folder for the task.' + sLineBreak +
    '3. Navigate to the relevant workspace folder and read its `CONTEXT.md`.' + sLineBreak +
    '4. Load only the `_config/` files specified by that workspace.' + sLineBreak +
    '5. Complete the work and save the output in that workspace''s `output/` folder.' + sLineBreak + sLineBreak +
    '**Never load all `_config/` files at once.**' + sLineBreak + sLineBreak +
    '## Critical Rules (Always Apply)' + sLineBreak +
    '- Required/forbidden terminology: ' + TermTxt + sLineBreak +
    '- Recurring AI mistakes to always avoid: ' + ErrTxt + sLineBreak +
    '- Every output in `output/` is a human editing surface before proceeding.' + sLineBreak + sLineBreak +
    '## Role Context and Quality Standard' + sLineBreak +
    '- What "good" looks like: ' + GoodTxt + sLineBreak +
    '- Common source materials (Layer 4): ' + SrcTxt + sLineBreak;

  CreateICMFile(FullBasePath + PathDelim + 'CLAUDE.md', ClaudeContent, Log, Result);

  // 2. Layer 1: CONTEXT.md (Router)
  ContextContent := '# CONTEXT.md - Task Router' + sLineBreak +
    '*Layer 1 - Read this file after CLAUDE.md.*' + sLineBreak + sLineBreak +
    '## Task Routing Table' + sLineBreak +
    '| Task | Workspace | Load from `_config/` |' + sLineBreak +
    '|------|-----------|----------------------|' + sLineBreak +
    RoutingRows + sLineBreak +
    '## Reference Files Index (Layer 3)' + sLineBreak +
    '| File | Contents | When to Load |' + sLineBreak +
    '|------|----------|--------------|' + sLineBreak +
    '| `_config/voice.md` | Tone, formatting, quality standards, and examples | Any writing task |' + sLineBreak +
    '| `_config/terminology.md` | Required/forbidden terms and corrections | Any domain deliverable |' + sLineBreak +
    '| `_config/audiences.md` | Audience profiles and tone adjustments | When the deliverable varies by audience |' + sLineBreak + sLineBreak +
    '## Workspace Index' + sLineBreak +
    '| Folder | What It Produces |' + sLineBreak +
    '|--------|------------------|' + sLineBreak +
    IndexRows + sLineBreak +
    '## Edit-at-the-Source Principle' + sLineBreak +
    'If you repeatedly fix the same mistake in outputs, update the folder''s `CONTEXT.md` or the files in `_config/` instead of only fixing the current deliverable.' + sLineBreak;

  CreateICMFile(FullBasePath + PathDelim + 'CONTEXT.md', ContextContent, Log, Result);

  // 3. Layer 3: _config/voice.md, terminology.md, audiences.md
  VoiceContent := '# voice.md - Tone of Voice and Quality Standard' + sLineBreak +
    '*Layer 3 - Load only when specified by the stage CONTEXT.md.*' + sLineBreak + sLineBreak +
    '## What "Good" Looks Like' + sLineBreak +
    GoodTxt + sLineBreak + sLineBreak +
    '## What to Always Avoid (Common AI Mistakes)' + sLineBreak +
    ErrTxt + sLineBreak + sLineBreak +
    '## Good vs. Bad Comparison' + sLineBreak +
    '| Avoid (Bad) | Prefer (Good) |' + sLineBreak +
    '|-------------|---------------|' + sLineBreak +
    '| Generic, wordy text focused on internal mechanics | Direct, scannable language focused on concrete value |' + sLineBreak +
    '| Mixing multiple topics without clear structure | Objective bullet points, tables, and verifiable next steps |' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'voice.md', VoiceContent, Log, Result);

  TermContent := '# terminology.md - Terminology Rules' + sLineBreak +
    '*Layer 3 - Load to enforce team terminology consistency.*' + sLineBreak + sLineBreak +
    '## Team-Declared Rules' + sLineBreak +
    TermTxt + sLineBreak + sLineBreak +
    '## Terminology Table (Fill In and Expand Over Time)' + sLineBreak +
    '| Forbidden / Avoid | Required / Preferred | Notes |' + sLineBreak +
    '|-------------------|----------------------|-------|' + sLineBreak +
    '| (add term) | (add replacement) | (usage context) |' + sLineBreak + sLineBreak +
    '## Recurring Corrections Log' + sLineBreak +
    '- ' + ErrTxt + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'terminology.md', TermContent, Log, Result);

  AudContent := '# audiences.md - Audiences and Tone Variations' + sLineBreak +
    '*Layer 3 - Load when content must adapt to the reader''s profile.*' + sLineBreak + sLineBreak +
    '## Mapped Audiences' + sLineBreak +
    AudTxt + sLineBreak + sLineBreak +
    '## Adaptation Matrix' + sLineBreak +
    '| Audience | Technical Level | Primary Focus | Preferred Format |' + sLineBreak +
    '|----------|-----------------|---------------|------------------|' + sLineBreak +
    '| Leadership / Executives | Low to medium | Impact, risk, and decisions | Short, direct overview |' + sLineBreak +
    '| Internal Teams | Medium | Operational clarity and next steps | Scannable list or table |' + sLineBreak +
    '| Specialists / Technical | High | Precision and verifiable details | Structured specification |' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_config' + PathDelim + 'audiences.md', AudContent, Log, Result);

  // 4. Layer 2: Workspace folders for each recurring deliverable
  for i := 0 to Length(Slugs) - 1 do
  begin
    WsContract := '# ' + Slugs[i] + '/CONTEXT.md' + sLineBreak +
      '*Layer 2 - Stage contract for: ' + Titles[i] + '.*' + sLineBreak + sLineBreak +
      '## What This Workspace Does' + sLineBreak +
      '- Produces: **' + Titles[i] + '** deliverables aligned with team standards.' + sLineBreak +
      '- Does not produce: deliverables outside this scope (consult the root `CONTEXT.md` for other workspaces).' + sLineBreak + sLineBreak +
      '## Inputs' + sLineBreak + sLineBreak +
      '### Always Load from `_config/`' + sLineBreak +
      '- `../_config/voice.md`' + sLineBreak +
      '- `../_config/terminology.md`' + sLineBreak + sLineBreak +
      '### Load When Applicable' + sLineBreak +
      '- `../_config/audiences.md` - when the deliverable targets a specific audience' + sLineBreak +
      '- `references/` - templates, approved examples, and checklists specific to this stage' + sLineBreak + sLineBreak +
      '### Layer 4 - Working Inputs (provided per run)' + sLineBreak +
      '- ' + SrcTxt + sLineBreak + sLineBreak +
      '## Process' + sLineBreak + sLineBreak +
      '### Step 1 - Analyze Inputs' + sLineBreak +
      'Read all Layer 4 source material thoroughly and identify the target audience and objective.' + sLineBreak + sLineBreak +
      '### Step 2 - Structure and Draft' + sLineBreak +
      'Produce the draft of **' + Titles[i] + '** applying the tone from `voice.md` and rules from `terminology.md`.' + sLineBreak + sLineBreak +
      '### Step 3 - Quality Check (Review Gate)' + sLineBreak +
      '- Confirm it meets the quality standard: ' + GoodTxt + sLineBreak +
      '- Verify that no recurring mistake occurred: ' + ErrTxt + sLineBreak + sLineBreak +
      '## Outputs' + sLineBreak +
      'Write completed work to `' + Slugs[i] + '/output/`.' + sLineBreak + sLineBreak +
      '| Output Type | Filename Format | Notes |' + sLineBreak +
      '|-------------|-----------------|-------|' + sLineBreak +
      '| ' + EscapeMarkdownCell(Titles[i]) + ' | `YYYY-MM-DD_' + Slugs[i] + '_v1.md` | Mandatory human review before finalizing |' + sLineBreak + sLineBreak +
      '## Format Reference' + sLineBreak +
      'Add 1 to 2 real approved examples of this category here (or in `references/`).' + sLineBreak;

    CreateICMFile(FullBasePath + PathDelim + Slugs[i] + PathDelim + 'CONTEXT.md', WsContract, Log, Result);

    RefReadme := '# Local References: ' + Titles[i] + sLineBreak +
      'Place approved examples, templates, and reference materials specific to `' + Slugs[i] + '` here.' + sLineBreak;
    CreateICMFile(FullBasePath + PathDelim + Slugs[i] + PathDelim + 'references' + PathDelim + 'README.md', RefReadme, Log, Result);

    CreateICMFile(FullBasePath + PathDelim + Slugs[i] + PathDelim + 'output' + PathDelim + '.gitkeep', '', Log, Result);
  end;

  // 5. _session-log/
  SessionLogContent := '# Session Log (_session-log)' + sLineBreak +
    '*Persistent memory across work sessions.*' + sLineBreak + sLineBreak +
    'When resuming previous work, read the most recent log entry before continuing.' + sLineBreak + sLineBreak +
    '## Template (YYYY-MM-DD_topic.md)' + sLineBreak +
    '```markdown' + sLineBreak +
    '# Session: [Topic]' + sLineBreak +
    'Date: YYYY-MM-DD' + sLineBreak + sLineBreak +
    '## Decisions' + sLineBreak +
    '- ...' + sLineBreak + sLineBreak +
    '## Next Steps' + sLineBreak +
    '- ...' + sLineBreak +
    '```' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '_session-log' + PathDelim + 'README.md', SessionLogContent, Log, Result);

  // 6. .gitignore
  GitignoreContent := '# System temporary files' + sLineBreak +
    '__pycache__/' + sLineBreak +
    '*.pyc' + sLineBreak +
    '.DS_Store' + sLineBreak +
    '*.tmp' + sLineBreak;
  CreateICMFile(FullBasePath + PathDelim + '.gitignore', GitignoreContent, Log, Result);

  if Assigned(Log) then
  begin
    Log.Add('');
    Log.Add('[OK] Full ICM Workspace ''' + ProjectName + ''' created successfully!');
  end;
end;

// =============================================================================
// NATIVE GRAPHICAL USER INTERFACE - WINDOWS (Win32 API + SHBrowseForFolderW)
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
  gChosenMode: Integer = 0; // 1 = Simple, 2 = Full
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
              if SelectDirectoryWindows(Wnd, 'Select the directory where the ICM Workspace will be created:', ChosenDir) then
                SetWindowTextW(gEditDir, PWideChar(UTF8Decode(ChosenDir)));
              Exit(0);
            end;

          ID_BTN_NEXT:
            begin
              ProjName := Trim(GetEditTextUTF8(gEditProject));
              TargetDir := Trim(GetEditTextUTF8(gEditDir));

              if ProjName = '' then
              begin
                MessageBoxW(Wnd, 'Please enter the ICM project folder name.', 'Required Field', MB_OK or MB_ICONWARNING);
                SetFocus(gEditProject);
                Exit(0);
              end;

              if TargetDir = '' then
              begin
                MessageBoxW(Wnd, 'Please choose a destination directory by clicking "Browse...".', 'Required Field', MB_OK or MB_ICONWARNING);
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
    'ICM Workspace Generator - Initial Setup',
    WS_OVERLAPPED or WS_CAPTION or WS_SYSMENU or WS_MINIMIZEBOX,
    PosX, PosY, WinW, WinH, 0, 0, HInstance, nil);

  if hWndMain = 0 then Exit(False);
  hFont := GetStockObject(DEFAULT_GUI_FONT);

  hCtrl := CreateWindowExW(0, 'STATIC', '1. Choose the ICM workspace model:',
    WS_CHILD or WS_VISIBLE, 20, 16, 520, 20, hWndMain, 0, HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  gRadioSimple := CreateWindowExW(0, 'BUTTON',
    '1 - Simple Model (icm-template: 01_research, 02_outline, 03_production)',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or WS_GROUP or BS_AUTORADIOBUTTON,
    28, 40, 520, 22, hWndMain, HMENU(ID_RADIO_SIMPLE), HInstance, nil);
  SendMessageW(gRadioSimple, WM_SETFONT, WPARAM(hFont), 1);
  SendMessageW(gRadioSimple, BM_SETCHECK, BST_CHECKED, 0);

  gRadioFull := CreateWindowExW(0, 'BUTTON',
    '2 - Full Model (7-question SKILL.md interview + tailored folders)',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_AUTORADIOBUTTON,
    28, 66, 520, 22, hWndMain, HMENU(ID_RADIO_FULL), HInstance, nil);
  SendMessageW(gRadioFull, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'STATIC', '2. ICM project folder name:',
    WS_CHILD or WS_VISIBLE, 20, 102, 520, 20, hWndMain, 0, HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  gEditProject := CreateWindowExW(WS_EX_CLIENTEDGE, 'EDIT', PWideChar(UTF8Decode(DefaultProjName)),
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or ES_AUTOHSCROLL,
    20, 124, 525, 25, hWndMain, HMENU(ID_EDIT_PROJECT), HInstance, nil);
  SendMessageW(gEditProject, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'STATIC', '3. Destination directory:',
    WS_CHILD or WS_VISIBLE, 20, 160, 520, 20, hWndMain, 0, HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  gEditDir := CreateWindowExW(WS_EX_CLIENTEDGE, 'EDIT', PWideChar(UTF8Decode(DefaultDir)),
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or ES_AUTOHSCROLL,
    20, 182, 415, 25, hWndMain, HMENU(ID_EDIT_DIR), HInstance, nil);
  SendMessageW(gEditDir, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Browse...',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_PUSHBUTTON,
    445, 181, 100, 27, hWndMain, HMENU(ID_BTN_BROWSE), HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Continue / Create',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_DEFPUSHBUTTON,
    305, 226, 135, 32, hWndMain, HMENU(ID_BTN_NEXT), HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Cancel',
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
    'Full ICM Model - Discovery Interview (7 Questions)',
    WS_OVERLAPPED or WS_CAPTION or WS_SYSMENU or WS_MINIMIZEBOX,
    PosX, PosY, WinW, WinH, 0, 0, HInstance, nil);

  if hWndMain = 0 then Exit(False);
  hFont := GetStockObject(DEFAULT_GUI_FONT);

  Y := 14;
  gQ1 := AddField('1. What is your role? (title, responsibilities, collaborators)',
    'Product Marketing Manager (PMM), collaborates with Product, Sales, and CS', ID_Q1_ROLE);
  gQ2 := AddField('2. What recurring deliverables do you produce? (comma-separated - become folders)',
    'Release Notes, Enablement Decks, Event Prep, Reports', ID_Q2_DELIV);
  gQ3 := AddField('3. Who are your audiences and how does tone shift between them?',
    'Sales and CS (direct and practical), Leadership (executive), Technical (precise)', ID_Q3_AUDIENCE);
  gQ4 := AddField('4. What terminology rules does your team follow? (required/forbidden terms)',
    'Always use customer (never client) and overview for AI outputs', ID_Q4_TERMS);
  gQ5 := AddField('5. What does "good" look like? (quality standard / examples)',
    'Plain language, scannable structure, and focus on customer value', ID_Q5_GOOD);
  gQ6 := AddField('6. What mistakes does AI keep making with your content? (become Critical Rules)',
    'Avoid em dashes, generic jargon, and wordy prose', ID_Q6_ERRORS);
  gQ7 := AddField('7. What source materials do you usually start from? (Layer 4)',
    'PRDs, briefs, meeting notes, research data, and previous deliverables', ID_Q7_SOURCES);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Create Full Workspace',
    WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_DEFPUSHBUTTON,
    370, Y + 8, 170, 32, hWndMain, HMENU(ID_BTN_FINISH), HInstance, nil);
  SendMessageW(hCtrl, WM_SETFONT, WPARAM(hFont), 1);

  hCtrl := CreateWindowExW(0, 'BUTTON', 'Cancel',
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
          'ICM Workspace "' + gChosenProjName + '" created successfully!' + sLineBreak + sLineBreak +
          'Location: ' + FullPath + sLineBreak +
          'New files created: ' + IntToStr(CreatedCount)
        );
        MessageBoxW(0, PWideChar(MsgText), 'ICM Workspace Created', MB_OK or MB_ICONINFORMATION);
      except
        on E: Exception do
        begin
          MsgText := UTF8Decode('Error creating ICM workspace:' + sLineBreak + E.Message);
          MessageBoxW(0, PWideChar(MsgText), 'Error', MB_OK or MB_ICONERROR);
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
// NATIVE GRAPHICAL USER INTERFACE - LINUX (Zenity / KDialog + Native Picker)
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
    // Step 1: Choose 1-Simple Model or 2-Full Model
    ExitCode := RunDialogCommand(ZenityPath, [
      '--list',
      '--radiolist',
      '--title=ICM Workspace Generator',
      '--text=Which ICM workspace model would you like to create?',
      '--column=Sel',
      '--column=Option',
      '--column=Description',
      'TRUE',  '1', 'Simple Model (icm-template: 01_research, 02_outline, 03_production)',
      'FALSE', '2', 'Full Model (7-question SKILL.md interview + tailored folders)',
      '--width=660',
      '--height=260'
    ], OutText);

    if ExitCode <> 0 then Exit;
    if Trim(OutText) = '2' then ModeNum := 2 else ModeNum := 1;

    // Step 2: Folder name
    ExitCode := RunDialogCommand(ZenityPath, [
      '--entry',
      '--title=ICM Workspace Generator',
      '--text=Enter the ICM project folder name:',
      '--entry-text=' + DefaultProjName,
      '--width=460'
    ], OutText);

    if ExitCode <> 0 then Exit;
    ProjName := Trim(OutText);
    if ProjName = '' then ProjName := DefaultProjName;

    // Step 3: Native OS directory picker
    ExitCode := RunDialogCommand(ZenityPath, [
      '--file-selection',
      '--directory',
      '--title=Choose where to create the "' + ProjName + '" folder',
      '--filename=' + IncludeTrailingPathDelimiter(DefaultDir)
    ], OutText);

    if ExitCode <> 0 then Exit;
    TargetDir := Trim(OutText);
    if TargetDir = '' then Exit;

    // Step 4 (Full Model only): 7 questions from SKILL.md
    if ModeNum = 2 then
    begin
      ExitCode := RunDialogCommand(ZenityPath, [
        '--forms',
        '--title=Full ICM Model - Discovery Interview (SKILL.md)',
        '--text=Answer the 7 questions to tailor your ICM workspace (leave blank to use defaults):',
        '--separator=' + #31,
        '--width=680',
        '--add-entry=1. Your role (title, responsibilities, collaborators)',
        '--add-entry=2. Recurring deliverables (comma-separated - become folders)',
        '--add-entry=3. Who are your audiences and how does tone shift?',
        '--add-entry=4. Terminology rules (required/forbidden terms)',
        '--add-entry=5. What does "good" look like? (examples/standards)',
        '--add-entry=6. Recurring AI mistakes to avoid (Critical Rules)',
        '--add-entry=7. Common source materials (PRDs, briefs, data)'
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

        MsgText := 'ICM Workspace "' + ProjName + '" created successfully!' + LineEnding + LineEnding +
          'Model: ' + IntToStr(ModeNum) + LineEnding +
          'Location: ' + FullPath + LineEnding +
          'New files created: ' + IntToStr(CreatedCount);
        RunDialogCommand(ZenityPath, [
          '--info',
          '--no-markup',
          '--title=ICM Workspace Created',
          '--width=520',
          '--text=' + MsgText
        ], OutText);
      except
        on E: Exception do
          RunDialogCommand(ZenityPath, [
            '--error',
            '--no-markup',
            '--title=Error Creating ICM Workspace',
            '--width=460',
            '--text=An error occurred: ' + E.Message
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
      '--title', 'ICM Workspace Generator',
      '--radiolist', 'Which ICM workspace model would you like to create?',
      '1', 'Simple Model (icm-template: research, outline, production)', 'on',
      '2', 'Full Model (7-question SKILL.md interview + tailored folders)', 'off'
    ], OutText);
    if ExitCode <> 0 then Exit;
    if Trim(OutText) = '2' then ModeNum := 2 else ModeNum := 1;

    ExitCode := RunDialogCommand(KDialogPath, [
      '--title', 'ICM Workspace Generator',
      '--inputbox', 'Enter the ICM project folder name:', DefaultProjName
    ], OutText);
    if ExitCode <> 0 then Exit;
    ProjName := Trim(OutText);
    if ProjName = '' then ProjName := DefaultProjName;

    ExitCode := RunDialogCommand(KDialogPath, [
      '--title', 'Choose where to create the ICM Workspace folder',
      '--getexistingdirectory', DefaultDir
    ], OutText);
    if ExitCode <> 0 then Exit;
    TargetDir := Trim(OutText);
    if TargetDir = '' then Exit;

    if ModeNum = 2 then
    begin
      if RunDialogCommand(KDialogPath, ['--title', 'Question 1/7', '--inputbox', '1. What is your role? (title, responsibilities, collaborators)', ''], Profile.Role) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Question 2/7', '--inputbox', '2. What types of work do you produce? (comma-separated)', 'Release Notes, Documentation, Reports, Events'], Profile.Deliverables) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Question 3/7', '--inputbox', '3. Who are your audiences and how does tone shift?', ''], Profile.Audiences) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Question 4/7', '--inputbox', '4. What terminology rules does your team follow?', ''], Profile.Terminology) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Question 5/7', '--inputbox', '5. What does "good" look like? (examples/standards)', ''], Profile.WhatIsGood) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Question 6/7', '--inputbox', '6. What mistakes does AI keep making with your content?', ''], Profile.CommonAIErrors) <> 0 then Exit;
      if RunDialogCommand(KDialogPath, ['--title', 'Question 7/7', '--inputbox', '7. What source materials do you usually start from?', ''], Profile.SourceMaterials) <> 0 then Exit;
    end;

    Log := TStringList.Create;
    try
      try
        if ModeNum = 1 then
          CreatedCount := ScaffoldSimpleWorkspace(TargetDir, ProjName, DefaultDesc, GetDefaultSimpleStages, Log, FullPath)
        else
          CreatedCount := ScaffoldFullWorkspace(TargetDir, ProjName, Profile, Log, FullPath);

        MsgText := 'ICM Workspace "' + ProjName + '" created successfully!' + LineEnding + LineEnding +
          'Location: ' + FullPath + LineEnding +
          'New files created: ' + IntToStr(CreatedCount);
        RunDialogCommand(KDialogPath, ['--title', 'ICM Workspace Created', '--msgbox', MsgText], OutText);
      except
        on E: Exception do
          RunDialogCommand(KDialogPath, ['--title', 'Error', '--error', 'An error occurred: ' + E.Message], OutText);
      end;
    finally
      Log.Free;
    end;
    Exit;
  end;

  // 3. Interactive terminal fallback (SSH / headless)
  WriteLn('=== ICM Workspace Generator (Terminal Mode) ===');
  WriteLn('1 - Simple Model (icm-template)');
  WriteLn('2 - Full Model (7-question SKILL.md interview)');
  Write('Choose model [1]: ');
  ReadLn(ModeChoice);
  if Trim(ModeChoice) = '2' then ModeNum := 2 else ModeNum := 1;

  Write('Project folder name [' + DefaultProjName + ']: ');
  ReadLn(ProjName);
  ProjName := Trim(ProjName);
  if ProjName = '' then ProjName := DefaultProjName;

  Write('Destination directory [' + DefaultDir + ']: ');
  ReadLn(TargetDir);
  TargetDir := Trim(TargetDir);
  if TargetDir = '' then TargetDir := DefaultDir;

  if ModeNum = 2 then
  begin
    WriteLn('');
    WriteLn('--- Discovery Interview (7 Questions from SKILL.md) ---');
    Write('1. What is your role? '); ReadLn(Profile.Role);
    Write('2. What recurring deliverables do you produce (comma-separated)? '); ReadLn(Profile.Deliverables);
    Write('3. Who are your audiences and how does tone shift? '); ReadLn(Profile.Audiences);
    Write('4. What terminology rules does your team follow? '); ReadLn(Profile.Terminology);
    Write('5. What does "good" look like? '); ReadLn(Profile.WhatIsGood);
    Write('6. What mistakes does AI keep making with your content? '); ReadLn(Profile.CommonAIErrors);
    Write('7. What source materials do you usually start from? '); ReadLn(Profile.SourceMaterials);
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
// Main Execution Block
// =============================================================================
var
  ProjName, ProjDesc, TargetDir, FullPath: string;
  Log: TStringList;
begin
  ProjName := 'new_icm_project';
  ProjDesc := 'Structured operational workspace for sequential AI execution with human oversight.';
  TargetDir := GetCurrentDir;

  // Direct CLI mode (script-friendly: icmCreateEN <name> <dir>)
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
          WriteLn(StdErr, '[ERROR] ', E.Message);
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
      ProjName := 'new_icm_project';
    end;
  end;

  {$IFDEF WINDOWS}
  RunWindowsGUI(ProjName, ProjDesc, TargetDir);
  {$ELSE}
  RunLinuxGUI(ProjName, ProjDesc, TargetDir);
  {$ENDIF}
end.
