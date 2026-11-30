{
   Commander: Total Commander style special folders (Desktop, Downloads,
   Documents, Pictures, Screenshots, Screen recordings) in the drives list
   drop down.
}

unit uSpecialFolderDrives;

{$mode objfpc}{$H+}

interface

uses
  uDrive;

{en
   Appends the existing user special folders to the drives list
   as dtSpecial entries without a display name (drive letter).
}
procedure AddSpecialFolderDrives(ADrivesList: TDrivesList);

{en
   Returns @true if the drive is a special folder entry.
}
function IsSpecialFolderDrive(ADrive: PDrive): Boolean;

implementation

uses
  SysUtils, Windows, ShellApi, LazUTF8, DCOSUtils, uShellFolder;

const
  FOLDERID_Desktop: TGUID = '{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}';
  FOLDERID_Documents: TGUID = '{FDD39AD0-238F-46AF-ADB4-6C85480369C7}';
  FOLDERID_Pictures: TGUID = '{33E28130-4E1E-4676-835A-98395C3BC3BB}';
  FOLDERID_Videos: TGUID = '{18989B1D-99B5-455B-841C-AB7C74E4DDFC}';
  FOLDERID_Screenshots: TGUID = '{B7BEDE81-DF94-4682-A7D8-57A52620B86F}';

  // The Snipping Tool creates this folder inside Videos with a localized name
  ScreenRecordingNames: array[0..1] of String = ('Screen Recordings', 'Képernyőfelvételek');

  SpecialFolderFileSystem = 'Folder';

function GetShellDisplayName(const APath: String): String;
var
  SFI: TSHFileInfoW;
begin
  FillChar(SFI, SizeOf(SFI), 0);
  if (SHGetFileInfoW(PWideChar(UTF8ToUTF16(APath)), 0, SFI, SizeOf(SFI), SHGFI_DISPLAYNAME) <> 0) and
     (SFI.szDisplayName[0] <> #0) then
    Result:= UTF16ToUTF8(UnicodeString(SFI.szDisplayName))
  else
    Result:= ExtractFileName(ExcludeTrailingPathDelimiter(APath));
end;

procedure AddFolder(ADrivesList: TDrivesList; const APath: String);
var
  I: Integer;
  ADrive: PDrive;
begin
  if (APath = EmptyStr) or (not mbDirectoryExists(APath)) then Exit;
  // Skip duplicates (e.g. Screenshots redirected to Pictures)
  for I:= 0 to ADrivesList.Count - 1 do
  begin
    if IsSpecialFolderDrive(ADrivesList[I]) and
       SameText(ExcludeTrailingPathDelimiter(ADrivesList[I]^.Path), ExcludeTrailingPathDelimiter(APath)) then
      Exit;
  end;
  New(ADrive);
  FillChar(ADrive^, SizeOf(TDrive), 0);
  ADrive^.DisplayName:= EmptyStr;
  ADrive^.Path:= IncludeTrailingPathDelimiter(APath);
  ADrive^.DeviceId:= ExcludeTrailingPathDelimiter(APath);
  ADrive^.DriveLabel:= GetShellDisplayName(APath);
  ADrive^.DriveType:= dtSpecial;
  ADrive^.FileSystem:= SpecialFolderFileSystem;
  ADrive^.IsMediaAvailable:= True;
  ADrive^.IsMounted:= True;
  ADrivesList.Add(ADrive);
end;

procedure AddKnownFolder(ADrivesList: TDrivesList; const rfid: TGUID);
var
  APath: String;
begin
  if GetKnownFolderPath(rfid, APath) then
    AddFolder(ADrivesList, APath);
end;

procedure AddSpecialFolderDrives(ADrivesList: TDrivesList);
var
  I: Integer;
  APath, AVideos: String;
begin
  try
    AddKnownFolder(ADrivesList, FOLDERID_Desktop);
    AddKnownFolder(ADrivesList, FOLDERID_Downloads);
    AddKnownFolder(ADrivesList, FOLDERID_Documents);
    AddKnownFolder(ADrivesList, FOLDERID_Pictures);
    AddKnownFolder(ADrivesList, FOLDERID_Screenshots);
    if GetKnownFolderPath(FOLDERID_Videos, AVideos) then
    begin
      for I:= Low(ScreenRecordingNames) to High(ScreenRecordingNames) do
      begin
        APath:= IncludeTrailingPathDelimiter(AVideos) + ScreenRecordingNames[I];
        if mbDirectoryExists(APath) then
        begin
          AddFolder(ADrivesList, APath);
          Break;
        end;
      end;
    end;
  except
    // Ignore shell errors, the drives list is still usable
  end;
end;

function IsSpecialFolderDrive(ADrive: PDrive): Boolean;
begin
  Result:= (ADrive^.DriveType = dtSpecial) and (ADrive^.DisplayName = EmptyStr) and
           (ADrive^.FileSystem = SpecialFolderFileSystem);
end;

end.
