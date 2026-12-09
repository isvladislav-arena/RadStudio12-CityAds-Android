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
    FClearBtn: TLabel;
    FCountLabel: TLabel;
    FCardsLayout: TLayout;
    FEmptyView: TLayout;

    FChipRects: TList<TRectangle>;
    FChipLabels: TList<TLabel>;
    FChipLines: TList<TRectangle>;

    FDetailBadge: TRectangle;
    FDetailBadgeText: TLabel;
    FDetailCategory: TLabel;
    FDetailTag: TRectangle;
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
    procedure ClearSearchClick(Sender: TObject);
    procedure ChipClick(Sender: TObject);
    procedure CardClick(Sender: TObject);
    procedure CardMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Single);
    procedure CardMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Single);
    procedure CardMouseLeave(Sender: TObject);
    procedure CardRestoreColor(Sender: TObject);
    procedure ResetClick(Sender: TObject);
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
  { Палитра в духе Яндекс Почты: белый фон, чёрный текст, жёлтый акцент }
  COL_YELLOW: TAlphaColor = $FFFFCC00;
  COL_BLACK: TAlphaColor = $FF21201F;
  COL_GREY: TAlphaColor = $FF8A8A8A;
  COL_BG: TAlphaColor = $FFF2F2F2;
  COL_DIVIDER: TAlphaColor = $FFE5E5E5;
  COL_UNREAD: TAlphaColor = $FFFFF8E0;
  COL_WHITE: TAlphaColor = $FFFFFFFF;
  CARD_H: Single = 100;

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
  ALabel.WordWrap := False;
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
  FCategories := ['Все', 'Совещания', 'Проблемы'];

  FAds := CreateMockAds;
  FChipRects := TList<TRectangle>.Create;
  FChipLabels := TList<TLabel>.Create;
  FChipLines := TList<TRectangle>.Create;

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
  FChipLines.Free;
  inherited Destroy;
end;

{ ---------- главный экран ---------- }

procedure TMainForm.BuildMainView;
var
  Bg, SearchBg, ResetBg, Divider, LensHandle: TRectangle;
  Lens: TCircle;
  TitleBar, SearchWrap, SearchBox, CatWrap, CatContent: TLayout;
  EmptyContent, ResetRoot: TLayout;
  EmptyLbl, ResetLbl: TLabel;
  CatScroll: THorzScrollBox;
  AdsScroll: TVertScrollBox;
begin
  FMainView := TLayout.Create(Self);
  FMainView.Parent := Self;
  FMainView.Align := TAlignLayout.Client;

  Bg := MakeRect(FMainView, COL_WHITE, 0);
  Bg.Align := TAlignLayout.Client;
  Bg.HitTest := False;

  { Заголовок: количество задач }
  TitleBar := TLayout.Create(Self);
  TitleBar.Parent := FMainView;
  TitleBar.Align := TAlignLayout.Top;
  TitleBar.Height := 46;
  TitleBar.HitTest := False;

  FCountLabel := MakeLabel(TitleBar, '', 15, COL_BLACK, True);
  FCountLabel.Align := TAlignLayout.Left;
  FCountLabel.Width := 240;
  FCountLabel.WordWrap := False;
  FCountLabel.TextSettings.HorzAlign := TTextAlign.Leading;
  FCountLabel.TextSettings.VertAlign := TTextAlign.Center;
  SetMargins(FCountLabel, 16, 0, 16, 0);

  { Поиск: серое скруглённое поле со значком лупы.
    Стандартный фон TEdit в Android рисует снизу толстую синюю линию —
    он скрывается в SearchApplyStyle. }
  SearchWrap := TLayout.Create(Self);
  SearchWrap.Parent := FMainView;
  SearchWrap.Align := TAlignLayout.Top;
  SearchWrap.Height := 46;

  SearchBox := TLayout.Create(Self);
  SearchBox.Parent := SearchWrap;
  SearchBox.Align := TAlignLayout.Top;
  SearchBox.Height := 38;
  SetMargins(SearchBox, 16, 0, 16, 8);

  SearchBg := MakeRect(SearchBox, COL_BG, 19);
  SearchBg.Align := TAlignLayout.Client;
  SearchBg.HitTest := False;

  { Лупа: кольцо и ручка под 45 градусов }
  Lens := TCircle.Create(Self);
  Lens.Parent := SearchBox;
  Lens.Width := 14;
  Lens.Height := 14;
  Lens.Position.X := 16;
  Lens.Position.Y := 10;
  Lens.Fill.Kind := TBrushKind.None;
  Lens.Stroke.Kind := TBrushKind.Solid;
  Lens.Stroke.Color := COL_GREY;
  Lens.Stroke.Thickness := 1.5;
  Lens.HitTest := False;

  LensHandle := MakeRect(SearchBox, COL_GREY, 1);
  LensHandle.Width := 2;
  LensHandle.Height := 7;
  LensHandle.Position.X := 28;
  LensHandle.Position.Y := 20;
  LensHandle.RotationAngle := -45;
  LensHandle.HitTest := False;

  FSearchEdit := TEdit.Create(Self);
  FSearchEdit.Parent := SearchBox;
  FSearchEdit.Align := TAlignLayout.Client;
  SetMargins(FSearchEdit, 40, 0, 36, 0);
  FSearchEdit.TextPrompt := ' Поиск: Ключевая фраза';
  FSearchEdit.TextSettings.Font.Size := 15;
  FSearchEdit.OnChange := SearchChanged;
  FSearchEdit.OnApplyStyleLookup := SearchApplyStyle;
  SearchApplyStyle(FSearchEdit);

  { Кнопка очистки справа: видна, только когда в поле есть текст }
  FClearBtn := MakeLabel(SearchBox, '×', 20, COL_GREY, False);
  FClearBtn.Align := TAlignLayout.Right;
  FClearBtn.Width := 24;
  FClearBtn.WordWrap := False;
  FClearBtn.TextSettings.HorzAlign := TTextAlign.Center;
  FClearBtn.TextSettings.VertAlign := TTextAlign.Center;
  FClearBtn.HitTest := True;
  FClearBtn.Visible := False;
  FClearBtn.OnClick := ClearSearchClick;
  SetMargins(FClearBtn, 0, 0, 10, 0);

  { Вкладки категорий }
  CatWrap := TLayout.Create(Self);
  CatWrap.Parent := FMainView;
  CatWrap.Align := TAlignLayout.Top;
  CatWrap.Height := 44;

  CatScroll := THorzScrollBox.Create(Self);
  CatScroll.Parent := CatWrap;
  CatScroll.Align := TAlignLayout.Client;

  CatContent := TLayout.Create(Self);
  CatScroll.AddObject(CatContent);
  CatContent.Align := TAlignLayout.Top;
  CatContent.Height := 44;
  CatContent.Width := 900;

  BuildCategories(CatContent);

  Divider := MakeRect(FMainView, COL_DIVIDER, 0);
  Divider.Align := TAlignLayout.Top;
  Divider.Height := 1;
  Divider.HitTest := False;

  { Список задач }
  AdsScroll := TVertScrollBox.Create(Self);
  AdsScroll.Parent := FMainView;
  AdsScroll.Align := TAlignLayout.Client;

  FCardsLayout := TLayout.Create(Self);
  AdsScroll.AddObject(FCardsLayout);
  FCardsLayout.Align := TAlignLayout.Top;
  FCardsLayout.Height := 600;

  { Пустое состояние: показывается, когда по фильтру нет задач.
    Содержимое создаётся один раз, поэтому кнопку можно нажимать. }
  FEmptyView := TLayout.Create(Self);
  FEmptyView.Parent := FMainView;
  FEmptyView.Align := TAlignLayout.Client;
  FEmptyView.Visible := False;

  EmptyContent := TLayout.Create(Self);
  EmptyContent.Parent := FEmptyView;
  EmptyContent.Align := TAlignLayout.Center;
  EmptyContent.Width := 320;
  EmptyContent.Height := 88;

  EmptyLbl := MakeLabel(EmptyContent, 'Ничего не найдено', 16, COL_GREY, False);
  EmptyLbl.Height := 24;
  EmptyLbl.TextSettings.HorzAlign := TTextAlign.Center;

  ResetRoot := TLayout.Create(Self);
  ResetRoot.Parent := EmptyContent;
  ResetRoot.Align := TAlignLayout.Top;
  ResetRoot.Height := 44;
  SetMargins(ResetRoot, 50, 20, 50, 0);

  ResetBg := MakeRect(ResetRoot, COL_YELLOW, 12);
  ResetBg.Align := TAlignLayout.Client;
  ResetBg.OnClick := ResetClick;

  ResetLbl := MakeLabel(ResetBg, 'Сбросить фильтр', 15, COL_BLACK, True);
  CenterLabel(ResetLbl);
end;

procedure TMainForm.BuildCategories(ACatContent: TLayout);
var
  I: Integer;
  TotalW, TabW: Single;
  TabRoot: TLayout;
  TabHit, TabLine: TRectangle;
  TabLbl: TLabel;
begin
  TotalW := 0;
  for I := 0 to High(FCategories) do
  begin
    TabW := 24 + Length(FCategories[I]) * 9;

    TabRoot := TLayout.Create(Self);
    TabRoot.Parent := ACatContent;
    TabRoot.Align := TAlignLayout.Left;
    TabRoot.Width := TabW;
    TabRoot.Height := 44;
    TabRoot.HitTest := False;
    SetMargins(TabRoot, 0, 0, 24, 0);
    if I = 0 then
      TabRoot.Margins.Left := 16;

    { Невидимая область нажатия и подпись вкладки }
    TabHit := MakeRect(TabRoot, COL_WHITE, 0);
    TabHit.Align := TAlignLayout.Client;
    TabHit.Tag := I;
    TabHit.OnClick := ChipClick;

    TabLbl := MakeLabel(TabHit, FCategories[I], 15, COL_GREY, False);
    CenterLabel(TabLbl);

    { Жёлтая полоска под выбранной вкладкой }
    TabLine := MakeRect(TabRoot, COL_YELLOW, 0);
    TabLine.Align := TAlignLayout.Bottom;
    TabLine.Height := 3;
    TabLine.Visible := False;
    TabLine.HitTest := False;

    FChipRects.Add(TabHit);
    FChipLabels.Add(TabLbl);
    FChipLines.Add(TabLine);

    TotalW := TotalW + TabW + 24;
  end;
  ACatContent.Width := TotalW + 16;
end;

procedure TMainForm.RefreshChips;
var
  I: Integer;
  Sel: Boolean;
begin
  for I := 0 to High(FCategories) do
  begin
    Sel := FCategories[I] = FSelectedCategory;
    FChipLines[I].Visible := Sel;
    if Sel then
    begin
      FChipLabels[I].TextSettings.FontColor := COL_BLACK;
      FChipLabels[I].TextSettings.Font.Style := [TFontStyle.fsBold];
    end
    else
    begin
      FChipLabels[I].TextSettings.FontColor := COL_GREY;
      FChipLabels[I].TextSettings.Font.Style := [];
    end;
  end;
end;

{ ---------- список задач ---------- }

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
begin
  for I := FCardsLayout.ChildrenCount - 1 downto 0 do
    FCardsLayout.Children[I].Free;

  Count := 0;
  TotalHeight := 0;

  for Ad in FAds do
  begin
    if Matches(Ad) then
    begin
      AddCard(Ad);
      Inc(Count);
      TotalHeight := TotalHeight + CARD_H;
    end;
  end;

  FCardsLayout.Height := TotalHeight;
  FEmptyView.Visible := Count = 0;
  FCountLabel.Text := Format('Всего задач: %d', [Count]);
end;

procedure TMainForm.AddCard(const Ad: TCityAd);
var
  Root, AvatarWrap, TextWrap, TitleRow, PlaceRow: TLayout;
  Bg, Stripe, Avatar, Chip, ImpTag, Divider: TRectangle;
  AvatarText, TitleLbl, DateLbl, DescLbl, ChipLbl, ImpLbl: TLabel;
begin
  Root := TLayout.Create(Self);
  Root.Parent := FCardsLayout;
  Root.Align := TAlignLayout.Top;
  Root.Height := CARD_H;

  { Строка списка без карточек и теней, как письма в Яндекс Почте }
  Bg := MakeRect(Root, COL_WHITE, 0);
  Bg.Align := TAlignLayout.Client;
  Bg.Tag := Ad.Id;
  Bg.OnClick := CardClick;
  Bg.OnMouseDown := CardMouseDown;
  Bg.OnMouseUp := CardMouseUp;
  Bg.OnMouseLeave := CardMouseLeave;

  { Важная задача: светло-жёлтый фон и жёлтая полоска слева }
  if Ad.IsImportant then
  begin
    Bg.Fill.Color := COL_UNREAD;
    { Полоска поверх фона, на всю высоту строки (высота задана CARD_H),
      чтобы значок и текст не сдвигались вправо }
    Stripe := MakeRect(Bg, COL_YELLOW, 0);
    Stripe.Width := 3;
    Stripe.Height := CARD_H;
    Stripe.Position.X := 0;
    Stripe.Position.Y := 0;
    Stripe.HitTest := False;
  end;

  { Круглый значок задачи: 16 + 40 + 16 = 72 px }
  AvatarWrap := TLayout.Create(Self);
  AvatarWrap.Parent := Bg;
  AvatarWrap.Align := TAlignLayout.Left;
  AvatarWrap.Width := 72;
  AvatarWrap.HitTest := False;

  Avatar := MakeRect(AvatarWrap, Ad.Color, 20);
  Avatar.Align := TAlignLayout.Top;
  Avatar.Height := 40;
  Avatar.HitTest := False;
  SetMargins(Avatar, 16, 14, 16, 0);

  AvatarText := MakeLabel(Avatar, Ad.IconText, 20, COL_WHITE, False);
  CenterLabel(AvatarText);

  TextWrap := TLayout.Create(Self);
  TextWrap.Parent := Bg;
  TextWrap.Align := TAlignLayout.Client;
  TextWrap.HitTest := False;
  SetMargins(TextWrap, 0, 12, 16, 0);

  { Заголовок и время }
  TitleRow := TLayout.Create(Self);
  TitleRow.Parent := TextWrap;
  TitleRow.Align := TAlignLayout.Top;
  TitleRow.Height := 20;
  TitleRow.HitTest := False;

  DateLbl := MakeLabel(TitleRow, Ad.DateText, 12, COL_GREY, False);
  DateLbl.Align := TAlignLayout.Right;
  DateLbl.Width := 92;
  DateLbl.WordWrap := False;
  DateLbl.TextSettings.HorzAlign := TTextAlign.Trailing;
  DateLbl.TextSettings.VertAlign := TTextAlign.Center;

  TitleLbl := MakeLabel(TitleRow, Ad.Title, 15, COL_BLACK, Ad.IsImportant);
  TitleLbl.Align := TAlignLayout.Client;
  TitleLbl.WordWrap := False;
  TitleLbl.TextSettings.Trimming := TTextTrimming.Character;
  TitleLbl.TextSettings.VertAlign := TTextAlign.Center;
  SetMargins(TitleLbl, 0, 0, 8, 0);

  { Начало описания }
  DescLbl := MakeLabel(TextWrap, Ad.Description, 13, COL_GREY, False);
  DescLbl.Height := 34;
  SetMargins(DescLbl, 0, 2, 0, 0);

  { Место серой плашкой, как вложение; метка «ВАЖНО» справа }
  PlaceRow := TLayout.Create(Self);
  PlaceRow.Parent := TextWrap;
  PlaceRow.Align := TAlignLayout.Top;
  PlaceRow.Height := 18;
  PlaceRow.HitTest := False;
  SetMargins(PlaceRow, 0, 2, 0, 0);

  Chip := MakeRect(PlaceRow, COL_BG, 8);
  Chip.Align := TAlignLayout.Left;
  Chip.Width := 16 + Length(Ad.Place) * 7;
  Chip.HitTest := False;

  ChipLbl := MakeLabel(Chip, Ad.Place, 12, COL_GREY, False);
  CenterLabel(ChipLbl);

  if Ad.IsImportant then
  begin
    ImpTag := MakeRect(PlaceRow, COL_YELLOW, 8);
    ImpTag.Align := TAlignLayout.Right;
    ImpTag.Width := 50;
    ImpTag.HitTest := False;
    SetMargins(ImpTag, 0, 1, 0, 1);

    ImpLbl := MakeLabel(ImpTag, 'ВАЖНО', 10, COL_BLACK, True);
    CenterLabel(ImpLbl);
  end;

  { Разделитель между строками }
  Divider := MakeRect(Bg, COL_DIVIDER, 0);
  Divider.Align := TAlignLayout.Bottom;
  Divider.Height := 1;
  Divider.HitTest := False;
  SetMargins(Divider, 72, 0, 0, 0);
end;

{ ---------- экран задачи ---------- }

procedure TMainForm.BuildDetailView;
var
  Bg, BackHit, Divider, Divider2: TRectangle;
  TopBar, BackRoot, DetailContent, HeadRow: TLayout;
  BackLbl, TagLbl: TLabel;
  DetailScroll: TVertScrollBox;
begin
  FDetailView := TLayout.Create(Self);
  FDetailView.Parent := Self;
  FDetailView.Align := TAlignLayout.Client;
  FDetailView.Visible := False;

  Bg := MakeRect(FDetailView, COL_WHITE, 0);
  Bg.Align := TAlignLayout.Client;
  Bg.HitTest := False;

  { Верхняя панель со стрелкой «Назад» }
  TopBar := TLayout.Create(Self);
  TopBar.Parent := FDetailView;
  TopBar.Align := TAlignLayout.Top;
  TopBar.Height := 52;

  BackRoot := TLayout.Create(Self);
  BackRoot.Parent := TopBar;
  BackRoot.Align := TAlignLayout.Left;
  BackRoot.Width := 48;
  BackRoot.HitTest := False;
  SetMargins(BackRoot, 8, 0, 0, 0);

  BackHit := MakeRect(BackRoot, COL_WHITE, 0);
  BackHit.Align := TAlignLayout.Client;
  BackHit.OnClick := BackClick;

  BackLbl := MakeLabel(BackHit, '←', 24, COL_BLACK, False);
  CenterLabel(BackLbl);

  Divider := MakeRect(FDetailView, COL_DIVIDER, 0);
  Divider.Align := TAlignLayout.Top;
  Divider.Height := 1;
  Divider.HitTest := False;

  { Содержимое прокручивается, если текст не помещается на экране }
  DetailScroll := TVertScrollBox.Create(Self);
  DetailScroll.Parent := FDetailView;
  DetailScroll.Align := TAlignLayout.Client;

  DetailContent := TLayout.Create(Self);
  DetailScroll.AddObject(DetailContent);
  DetailContent.Align := TAlignLayout.Top;
  DetailContent.Height := 424;

  { Значок, категория и метка «ВАЖНО» }
  HeadRow := TLayout.Create(Self);
  HeadRow.Parent := DetailContent;
  HeadRow.Align := TAlignLayout.Top;
  HeadRow.Height := 40;
  HeadRow.HitTest := False;
  SetMargins(HeadRow, 16, 16, 16, 0);

  FDetailBadge := MakeRect(HeadRow, COL_GREY, 20);
  FDetailBadge.Align := TAlignLayout.Left;
  FDetailBadge.Width := 40;
  FDetailBadge.HitTest := False;

  FDetailBadgeText := MakeLabel(FDetailBadge, '', 20, COL_WHITE, False);
  CenterLabel(FDetailBadgeText);

  FDetailCategory := MakeLabel(HeadRow, '', 13, COL_GREY, False);
  FDetailCategory.Align := TAlignLayout.Left;
  FDetailCategory.Width := 160;
  FDetailCategory.WordWrap := False;
  FDetailCategory.TextSettings.VertAlign := TTextAlign.Center;
  SetMargins(FDetailCategory, 12, 0, 0, 0);

  FDetailTag := MakeRect(HeadRow, COL_YELLOW, 9);
  FDetailTag.Align := TAlignLayout.Right;
  FDetailTag.Width := 54;
  FDetailTag.Visible := False;
  FDetailTag.HitTest := False;
  SetMargins(FDetailTag, 0, 11, 0, 11);

  TagLbl := MakeLabel(FDetailTag, 'ВАЖНО', 10, COL_BLACK, True);
  CenterLabel(TagLbl);

  FDetailTitle := MakeLabel(DetailContent, '', 20, COL_BLACK, True);
  FDetailTitle.Height := 56;
  SetMargins(FDetailTitle, 16, 16, 16, 0);

  FDetailMeta := MakeLabel(DetailContent, '', 13, COL_GREY, False);
  FDetailMeta.Height := 20;
  SetMargins(FDetailMeta, 16, 6, 16, 0);

  Divider2 := MakeRect(DetailContent, COL_DIVIDER, 0);
  Divider2.Align := TAlignLayout.Top;
  Divider2.Height := 1;
  SetMargins(Divider2, 16, 16, 16, 0);

  FDetailText := MakeLabel(DetailContent, '', 15, COL_BLACK, False);
  FDetailText.Height := 220;
  SetMargins(FDetailText, 16, 16, 16, 0);
end;

procedure TMainForm.ShowDetail(const Ad: TCityAd);
begin
  FDetailBadge.Fill.Color := Ad.Color;
  FDetailBadgeText.Text := Ad.IconText;

  FDetailCategory.Text := Ad.Category;
  FDetailTag.Visible := Ad.IsImportant;

  FDetailTitle.Text := Ad.Title;
  FDetailMeta.Text := Ad.Place + '  ·  ' + Ad.DateText;
  FDetailText.Text := Ad.Description;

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
  FClearBtn.Visible := Trim(FSearchEdit.Text) <> '';
  RefreshAds;
end;

procedure TMainForm.ClearSearchClick(Sender: TObject);
begin
  FSearchEdit.Text := '';
  FClearBtn.Visible := False;
  RefreshAds;
  FSearchEdit.SetFocus;
end;

procedure TMainForm.SearchApplyStyle(Sender: TObject);
var
  Res: TFmxObject;
begin
  { Убираем стандартный фон TEdit: в Android-стиле в нём снизу
    толстая синяя линия. Свой фон без линии — в BuildMainView. }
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

procedure TMainForm.CardMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
begin
  { Строка под пальцем становится серой }
  (Sender as TRectangle).Fill.Color := COL_BG;
end;

procedure TMainForm.CardMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
begin
  CardRestoreColor(Sender);
end;

procedure TMainForm.CardMouseLeave(Sender: TObject);
begin
  CardRestoreColor(Sender);
end;

procedure TMainForm.CardRestoreColor(Sender: TObject);
var
  Ad: TCityAd;
begin
  Ad := FindAdById((Sender as TControl).Tag);
  if Assigned(Ad) and Ad.IsImportant then
    (Sender as TRectangle).Fill.Color := COL_UNREAD
  else
    (Sender as TRectangle).Fill.Color := COL_WHITE;
end;

procedure TMainForm.ResetClick(Sender: TObject);
begin
  FSearchEdit.Text := '';
  FClearBtn.Visible := False;
  FSelectedCategory := 'Все';
  RefreshChips;
  RefreshAds;
end;

procedure TMainForm.BackClick(Sender: TObject);
begin
  FDetailView.Visible := False;
  FMainView.Visible := True;
end;

end.

