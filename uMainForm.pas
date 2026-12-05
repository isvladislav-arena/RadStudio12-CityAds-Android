unit uMainForm;

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Objects,
  FMX.Layouts, FMX.StdCtrls, FMX.Edit,
  uModels;

type
  TMainForm = class(TForm)
  private
    FAds: TList<TCityAd>;
    FCategories: TArray<string>;
    FSelectedCategory: string;

    FMainView: TLayout;
    FDetailView: TLayout;
    FSearchEdit: TEdit;
    FCountLabel: TLabel;
    FCardsLayout: TLayout;

    FChipRects: TList<TRectangle>;
    FChipLabels: TList<TLabel>;

    FDetailBadge: TRectangle;
    FDetailBadgeText: TLabel;
    FDetailCategory: TLabel;
    FDetailTitle: TLabel;
    FDetailMeta: TLabel;
    FDetailText: TLabel;

    procedure BuildMainView;
    procedure BuildDetailView;
    procedure BuildCategories(ACatContent: TLayout);
    procedure RefreshChips;
    procedure RefreshAds;
    procedure AddCard(const Ad: TCityAd);
    procedure ShowDetail(const Ad: TCityAd);
    function Matches(const Ad: TCityAd): Boolean;
    function FindAdById(AId: Integer): TCityAd;

    procedure SearchChanged(Sender: TObject);
    procedure SearchApplyStyle(Sender: TObject);
    procedure ChipClick(Sender: TObject);
    procedure CardClick(Sender: TObject);
    procedure BackClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

var
  MainForm: TMainForm;

implementation

uses
  uMockData;

const
  COL_BLUE: TAlphaColor = $FF2563EB;
  COL_BLUE_LIGHT: TAlphaColor = $FF3B82F6;
  COL_BG: TAlphaColor = $FFF2F4F7;
  COL_WHITE: TAlphaColor = $FFFFFFFF;
  COL_TEXT: TAlphaColor = $FF111827;
  COL_GREY: TAlphaColor = $FF6B7280;
  COL_STROKE: TAlphaColor = $FFE5E7EB;
  COL_ORANGE: TAlphaColor = $FFF97316;

{ ---------- вспомогательные процедуры построения UI ---------- }

procedure SetMargins(AControl: TControl; ALeft, ATop, ARight, ABottom: Single);
begin
  AControl.Margins.Left := ALeft;
  AControl.Margins.Top := ATop;
  AControl.Margins.Right := ARight;
  AControl.Margins.Bottom := ABottom;
end;

function MakeRect(AParent: TControl; AFill: TAlphaColor; ARadius: Single): TRectangle;
begin
  Result := TRectangle.Create(AParent);
  Result.Parent := AParent;
  Result.Fill.Color := AFill;
  Result.Stroke.Kind := TBrushKind.None;
  Result.XRadius := ARadius;
  Result.YRadius := ARadius;
end;

function MakeLabel(AParent: TControl; const AText: string; ASize: Single;
  AColor: TAlphaColor; ABold: Boolean): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.Align := TAlignLayout.Top;
  Result.Text := AText;
  Result.HitTest := False;
  Result.WordWrap := True;
  Result.TextSettings.Font.Size := ASize;
  Result.TextSettings.FontColor := AColor;
  if ABold then
    Result.TextSettings.Font.Style := [TFontStyle.fsBold];
end;

procedure CenterLabel(ALabel: TLabel);
begin
  ALabel.Align := TAlignLayout.Client;
  ALabel.TextSettings.HorzAlign := TTextAlign.Center;
  ALabel.TextSettings.VertAlign := TTextAlign.Center;
end;

{ ---------- жизненный цикл формы ---------- }

constructor TMainForm.Create(AOwner: TComponent);
begin
  { Форма собирается полностью в коде, без .fmx: CreateNew обходит
    загрузку ресурса формы (иначе EResNotFound: Resource TMainForm not found) }
  inherited CreateNew(AOwner, 0);
  Caption := 'ПромТех - Задачи';
  Width := 412;
  Height := 852;

  FSelectedCategory := 'Все';
  FCategories := ['Все', 'Город', 'ЖКХ', 'События', 'Транспорт', 'Работа', 'Задачи'];

  FAds := CreateMockAds;
  FChipRects := TList<TRectangle>.Create;
  FChipLabels := TList<TLabel>.Create;

  BuildMainView;
  BuildDetailView;
  RefreshChips;
  RefreshAds;
end;

destructor TMainForm.Destroy;
var
  Ad: TCityAd;
begin
  if Assigned(FAds) then
  begin
    for Ad in FAds do
      Ad.Free;
    FAds.Free;
  end;
  FChipRects.Free;
  FChipLabels.Free;
  inherited Destroy;
end;

{ ---------- главный экран ---------- }

procedure TMainForm.BuildMainView;
var
  Bg, HeaderBg, SearchBg, SearchLine: TRectangle;
  Header, HeaderRow, SearchWrap, SearchBox, CatWrap, CatContent: TLayout;
  TitleLbl, CatLbl: TLabel;
  CatScroll: THorzScrollBox;
  AdsScroll: TVertScrollBox;
begin
  FMainView := TLayout.Create(Self);
  FMainView.Parent := Self;
  FMainView.Align := TAlignLayout.Client;

  Bg := MakeRect(FMainView, COL_BG, 0);
  Bg.Align := TAlignLayout.Client;
  Bg.HitTest := False;

  { Шапка }
  Header := TLayout.Create(Self);
  Header.Parent := FMainView;
  Header.Align := TAlignLayout.Top;
  Header.Height := 74;

  HeaderBg := MakeRect(Header, COL_BLUE, 0);
  HeaderBg.Align := TAlignLayout.Client;
  HeaderBg.HitTest := False;

  HeaderRow := TLayout.Create(Self);
  HeaderRow.Parent := Header;
  HeaderRow.Align := TAlignLayout.Top;
  HeaderRow.Height := 38;
  SetMargins(HeaderRow, 16, 18, 16, 0);
  HeaderRow.HitTest := False;

  TitleLbl := MakeLabel(HeaderRow, 'ПромТех - Задачи', 19, COL_WHITE, True);
  TitleLbl.Align := TAlignLayout.Left;
  TitleLbl.Width := 208;
  TitleLbl.Height := 38;
  TitleLbl.WordWrap := False;
  TitleLbl.TextSettings.VertAlign := TTextAlign.Center;

  FCountLabel := MakeLabel(HeaderRow, '', 12, COL_BG, False);
  FCountLabel.Align := TAlignLayout.Left;
  FCountLabel.Width := 145;
  FCountLabel.Height := 38;
  SetMargins(FCountLabel, 8, 0, 0, 0);
  FCountLabel.WordWrap := False;
  FCountLabel.TextSettings.VertAlign := TTextAlign.Center;

  { Поиск }
  SearchWrap := TLayout.Create(Self);
  SearchWrap.Parent := FMainView;
  SearchWrap.Align := TAlignLayout.Top;
  SearchWrap.Height := 60;

  SearchBox := TLayout.Create(Self);
  SearchBox.Parent := SearchWrap;
  SearchBox.Align := TAlignLayout.Top;
  SearchBox.Height := 46;
  SetMargins(SearchBox, 16, 8, 16, 0);

  { Свой фон поля поиска: белая рамка 1 px. Стандартный фон TEdit в Android
    рисует снизу толстую (около 4 px) синюю линию — он скрывается
    в SearchApplyStyle, а вместо него остаётся тонкая линия 1 px. }
  SearchBg := MakeRect(SearchBox, COL_WHITE, 12);
  SearchBg.Align := TAlignLayout.Client;
  SearchBg.Stroke.Kind := TBrushKind.Solid;
  SearchBg.Stroke.Color := COL_STROKE;
  SearchBg.Stroke.Thickness := 1;
  SearchBg.HitTest := False;

  SearchLine := MakeRect(SearchBg, COL_BLUE, 0);
  SearchLine.Align := TAlignLayout.Bottom;
  SearchLine.Height := 1;
  SearchLine.HitTest := False;

  FSearchEdit := TEdit.Create(Self);
  FSearchEdit.Parent := SearchBox;
  FSearchEdit.Align := TAlignLayout.Client;
  FSearchEdit.TextPrompt := 'Ключевая фраза';
  FSearchEdit.TextSettings.Font.Size := 15;
  FSearchEdit.OnChange := SearchChanged;
  FSearchEdit.OnApplyStyleLookup := SearchApplyStyle;
  SearchApplyStyle(FSearchEdit);

  { Категории }
  CatWrap := TLayout.Create(Self);
  CatWrap.Parent := FMainView;
  CatWrap.Align := TAlignLayout.Top;
  CatWrap.Height := 52;

  CatLbl := MakeLabel(CatWrap, 'Категории:', 14, COL_TEXT, True);
  CatLbl.Align := TAlignLayout.Left;
  CatLbl.Width := 92;
  CatLbl.Height := 52;
  SetMargins(CatLbl, 16, 0, 4, 0);
  CatLbl.WordWrap := False;
  CatLbl.TextSettings.VertAlign := TTextAlign.Center;

  CatScroll := THorzScrollBox.Create(Self);
  CatScroll.Parent := CatWrap;
  CatScroll.Align := TAlignLayout.Client;

  CatContent := TLayout.Create(Self);
  CatScroll.AddObject(CatContent);
  CatContent.Align := TAlignLayout.Top;
  CatContent.Height := 52;
  CatContent.Width := 900;

  BuildCategories(CatContent);

  { Список задач }
  AdsScroll := TVertScrollBox.Create(Self);
  AdsScroll.Parent := FMainView;
  AdsScroll.Align := TAlignLayout.Client;
  SetMargins(AdsScroll, 0, 4, 0, 0);

  FCardsLayout := TLayout.Create(Self);
  AdsScroll.AddObject(FCardsLayout);
  FCardsLayout.Align := TAlignLayout.Top;
  FCardsLayout.Height := 600;
end;

procedure TMainForm.BuildCategories(ACatContent: TLayout);
var
  I: Integer;
  TotalW, ChipW: Single;
  ChipRoot: TLayout;
  ChipBg: TRectangle;
  ChipLbl: TLabel;
begin
  TotalW := 12;
  for I := 0 to High(FCategories) do
  begin
    ChipW := 24 + Length(FCategories[I]) * 9;

    ChipRoot := TLayout.Create(Self);
    ChipRoot.Parent := ACatContent;
    ChipRoot.Align := TAlignLayout.Left;
    ChipRoot.Width := ChipW;
    ChipRoot.Height := 52;
    SetMargins(ChipRoot, 4, 9, 4, 9);
    ChipRoot.HitTest := False;

    ChipBg := MakeRect(ChipRoot, COL_WHITE, 17);
    ChipBg.Align := TAlignLayout.Client;
    ChipBg.Stroke.Kind := TBrushKind.Solid;
    ChipBg.Stroke.Color := COL_STROKE;
    ChipBg.Stroke.Thickness := 1;
    ChipBg.Tag := I;
    ChipBg.OnClick := ChipClick;

    ChipLbl := MakeLabel(ChipBg, FCategories[I], 13, COL_TEXT, False);
    CenterLabel(ChipLbl);

    FChipRects.Add(ChipBg);
    FChipLabels.Add(ChipLbl);

    TotalW := TotalW + ChipW + 8;
  end;
  ACatContent.Width := TotalW + 12;
end;

procedure TMainForm.RefreshChips;
var
  I: Integer;
begin
  for I := 0 to High(FCategories) do
  begin
    if FCategories[I] = FSelectedCategory then
    begin
      FChipRects[I].Fill.Color := COL_BLUE;
      FChipLabels[I].TextSettings.FontColor := COL_WHITE;
      FChipLabels[I].TextSettings.Font.Style := [TFontStyle.fsBold];
    end
    else
    begin
      FChipRects[I].Fill.Color := COL_WHITE;
      FChipLabels[I].TextSettings.FontColor := COL_TEXT;
      FChipLabels[I].TextSettings.Font.Style := [];
    end;
  end;
end;

{ ---------- список карточек ---------- }

function TMainForm.Matches(const Ad: TCityAd): Boolean;
var
  S, Haystack: string;
begin
  Result := False;
  if (FSelectedCategory <> 'Все') and (Ad.Category <> FSelectedCategory) then
    Exit;

  S := Trim(FSearchEdit.Text);
  if S = '' then
  begin
    Result := True;
    Exit;
  end;

  Haystack := LowerCase(Ad.Title + ' ' + Ad.Description + ' ' + Ad.Place + ' ' + Ad.Category);
  Result := Pos(LowerCase(S), Haystack) > 0;
end;

procedure TMainForm.RefreshAds;
var
  I, Count: Integer;
  TotalHeight: Single;
  Ad: TCityAd;
  EmptyLbl: TLabel;
begin
  for I := FCardsLayout.ChildrenCount - 1 downto 0 do
    FCardsLayout.Children[I].Free;

  Count := 0;
  TotalHeight := 12;

  for Ad in FAds do
  begin
    if Matches(Ad) then
    begin
      AddCard(Ad);
      Inc(Count);
      TotalHeight := TotalHeight + 150 + 12;
    end;
  end;

  if Count = 0 then
  begin
    EmptyLbl := MakeLabel(FCardsLayout,
      'Ничего не найдено.' + #13#10 + 'Попробуйте другой запрос или категорию.',
      15, COL_GREY, False);
    EmptyLbl.Height := 64;
    SetMargins(EmptyLbl, 16, 24, 16, 0);
    EmptyLbl.TextSettings.HorzAlign := TTextAlign.Center;
    TotalHeight := 140;
  end;

  FCardsLayout.Height := TotalHeight;
  FCountLabel.Text := Format('Найдено задач: %d', [Count]);
end;

procedure TMainForm.AddCard(const Ad: TCityAd);
var
  Root, BadgeWrap, TextWrap: TLayout;
  Bg, Badge: TRectangle;
  BadgeText, CatLbl, TitleLbl, DescLbl, MetaLbl: TLabel;
begin
  Root := TLayout.Create(Self);
  Root.Parent := FCardsLayout;
  Root.Align := TAlignLayout.Top;
  Root.Height := 150;
  SetMargins(Root, 16, 6, 16, 6);

  Bg := MakeRect(Root, COL_WHITE, 16);
  Bg.Align := TAlignLayout.Client;
  Bg.Stroke.Kind := TBrushKind.Solid;
  Bg.Stroke.Color := COL_STROKE;
  Bg.Stroke.Thickness := 1;
  Bg.Tag := Ad.Id;
  Bg.OnClick := CardClick;

  BadgeWrap := TLayout.Create(Self);
  BadgeWrap.Parent := Bg;
  BadgeWrap.Align := TAlignLayout.Left;
  BadgeWrap.Width := 76;
  BadgeWrap.HitTest := False;

  Badge := MakeRect(BadgeWrap, Ad.Color, 27);
  Badge.Align := TAlignLayout.Center;
  Badge.Width := 54;
  Badge.Height := 54;
  Badge.HitTest := False;

  BadgeText := MakeLabel(Badge, Ad.IconText, 20, COL_WHITE, True);
  CenterLabel(BadgeText);

  TextWrap := TLayout.Create(Self);
  TextWrap.Parent := Bg;
  TextWrap.Align := TAlignLayout.Client;
  TextWrap.HitTest := False;
  SetMargins(TextWrap, 0, 10, 0, 8);

  CatLbl := MakeLabel(TextWrap, Ad.Category.ToUpper, 11, Ad.Color, True);
  CatLbl.Height := 18;
  SetMargins(CatLbl, 2, 0, 12, 0);
  if Ad.IsImportant then
    CatLbl.Text := CatLbl.Text + '  •  ВАЖНО';

  TitleLbl := MakeLabel(TextWrap, Ad.Title, 15, COL_TEXT, True);
  TitleLbl.Height := 40;
  SetMargins(TitleLbl, 2, 2, 12, 0);

  DescLbl := MakeLabel(TextWrap, Ad.Description, 12, COL_GREY, False);
  DescLbl.Height := 36;
  SetMargins(DescLbl, 2, 0, 12, 0);

  MetaLbl := MakeLabel(TextWrap, Ad.Place + ' • ' + Ad.DateText, 12, COL_GREY, False);
  MetaLbl.Height := 18;
  SetMargins(MetaLbl, 2, 2, 12, 0);
end;

{ ---------- экран деталей ---------- }

procedure TMainForm.BuildDetailView;
var
  Bg, TopBg, BackBg: TRectangle;
  TopBar, BackRoot, Content, BadgeRow: TLayout;
  TopTitleLbl, BackLbl: TLabel;
begin
  FDetailView := TLayout.Create(Self);
  FDetailView.Parent := Self;
  FDetailView.Align := TAlignLayout.Client;
  FDetailView.Visible := False;

  Bg := MakeRect(FDetailView, COL_BG, 0);
  Bg.Align := TAlignLayout.Client;
  Bg.HitTest := False;

  TopBar := TLayout.Create(Self);
  TopBar.Parent := FDetailView;
  TopBar.Align := TAlignLayout.Top;
  TopBar.Height := 68;

  TopBg := MakeRect(TopBar, COL_BLUE, 0);
  TopBg.Align := TAlignLayout.Client;
  TopBg.HitTest := False;

  BackRoot := TLayout.Create(Self);
  BackRoot.Parent := TopBar;
  BackRoot.Align := TAlignLayout.Left;
  BackRoot.Width := 124;
  SetMargins(BackRoot, 16, 15, 0, 15);
  BackRoot.HitTest := False;

  BackBg := MakeRect(BackRoot, COL_BLUE_LIGHT, 19);
  BackBg.Align := TAlignLayout.Client;
  BackBg.OnClick := BackClick;

  BackLbl := MakeLabel(BackBg, '‹  Назад', 14, COL_WHITE, True);
  CenterLabel(BackLbl);

  TopTitleLbl := MakeLabel(TopBar, 'Задача', 16, COL_WHITE, True);
  TopTitleLbl.Align := TAlignLayout.Client;
  SetMargins(TopTitleLbl, 124, 0, 16, 0);
  TopTitleLbl.TextSettings.HorzAlign := TTextAlign.Center;
  TopTitleLbl.TextSettings.VertAlign := TTextAlign.Center;

  Content := TLayout.Create(Self);
  Content.Parent := FDetailView;
  Content.Align := TAlignLayout.Top;
  Content.Height := 560;
  Content.HitTest := False;

  BadgeRow := TLayout.Create(Self);
  BadgeRow.Parent := Content;
  BadgeRow.Align := TAlignLayout.Top;
  BadgeRow.Height := 88;
  BadgeRow.HitTest := False;

  FDetailBadge := MakeRect(BadgeRow, COL_BLUE, 32);
  FDetailBadge.Align := TAlignLayout.Left;
  FDetailBadge.Width := 64;
  FDetailBadge.Height := 64;
  SetMargins(FDetailBadge, 16, 12, 0, 12);
  FDetailBadge.HitTest := False;

  FDetailBadgeText := MakeLabel(FDetailBadge, '!', 24, COL_WHITE, True);
  CenterLabel(FDetailBadgeText);

  FDetailCategory := MakeLabel(Content, '', 12, COL_BLUE, True);
  FDetailCategory.Height := 20;
  SetMargins(FDetailCategory, 16, 8, 16, 0);

  FDetailTitle := MakeLabel(Content, '', 20, COL_TEXT, True);
  FDetailTitle.Height := 62;
  SetMargins(FDetailTitle, 16, 4, 16, 0);

  FDetailMeta := MakeLabel(Content, '', 13, COL_GREY, False);
  FDetailMeta.Height := 22;
  SetMargins(FDetailMeta, 16, 2, 16, 0);

  FDetailText := MakeLabel(Content, '', 15, $FF374151, False);
  FDetailText.Height := 210;
  SetMargins(FDetailText, 16, 14, 16, 0);
end;

procedure TMainForm.ShowDetail(const Ad: TCityAd);
begin
  FDetailBadge.Fill.Color := Ad.Color;
  FDetailBadgeText.Text := Ad.IconText;

  FDetailCategory.Text := Ad.Category.ToUpper;
  if Ad.IsImportant then
  begin
    FDetailCategory.Text := FDetailCategory.Text + '  •  ВАЖНО';
    FDetailCategory.TextSettings.FontColor := COL_ORANGE;
  end
  else
    FDetailCategory.TextSettings.FontColor := COL_BLUE;

  FDetailTitle.Text := Ad.Title;
  FDetailMeta.Text := Ad.Place + '   •   ' + Ad.DateText;
  FDetailText.Text := Ad.Description + #13#10#13#10 +
    'Информация носит справочный характер и может обновляться. ' +
    'Следите за задачами в этом приложении.';

  FMainView.Visible := False;
  FDetailView.Visible := True;
end;

{ ---------- обработчики событий ---------- }

function TMainForm.FindAdById(AId: Integer): TCityAd;
var
  Ad: TCityAd;
begin
  Result := nil;
  for Ad in FAds do
    if Ad.Id = AId then
      Exit(Ad);
end;

procedure TMainForm.SearchChanged(Sender: TObject);
begin
  RefreshAds;
end;

procedure TMainForm.SearchApplyStyle(Sender: TObject);
var
  Res: TFmxObject;
begin
  { Убираем стандартный фон TEdit: в Android-стиле в нём снизу
    толстая синяя линия. Свой фон и тонкая линия — в BuildMainView. }
  Res := (Sender as TEdit).FindStyleResource('background');
  if Res is TControl then
    TControl(Res).Visible := False;
end;

procedure TMainForm.ChipClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := (Sender as TControl).Tag;
  if (Idx >= 0) and (Idx <= High(FCategories)) then
  begin
    FSelectedCategory := FCategories[Idx];
    RefreshChips;
    RefreshAds;
  end;
end;

procedure TMainForm.CardClick(Sender: TObject);
var
  Ad: TCityAd;
begin
  Ad := FindAdById((Sender as TControl).Tag);
  if Assigned(Ad) then
    ShowDetail(Ad);
end;

procedure TMainForm.BackClick(Sender: TObject);
begin
  FDetailView.Visible := False;
  FMainView.Visible := True;
end;

end.
