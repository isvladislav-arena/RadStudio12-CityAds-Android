unit uModels;

interface

uses
  System.UITypes,
  FMX.Types, FMX.Graphics;

type
  { Одна задача. Позже сюда легко добавить поля:
    PhotoUrl, Phone, AuthorId, Price и т.д. }
  TCityAd = class
  public
    Id: Integer;
    Title: string;
    Category: string;
    Description: string;
    Place: string;
    DateText: string;
    IconText: string;
    IsImportant: Boolean;
    Color: TAlphaColor;
    constructor Create(AId: Integer;
      const ATitle, ACategory, ADescription, APlace, ADateText,
      AIconText: string; AIsImportant: Boolean; AColor: TAlphaColor);
  end;

implementation

constructor TCityAd.Create(AId: Integer;
  const ATitle, ACategory, ADescription, APlace, ADateText,
  AIconText: string; AIsImportant: Boolean; AColor: TAlphaColor);
begin
  inherited Create;
  Id := AId;
  Title := ATitle;
  Category := ACategory;
  Description := ADescription;
  Place := APlace;
  DateText := ADateText;
  IconText := AIconText;
  IsImportant := AIsImportant;
  Color := AColor;
end;

end.
