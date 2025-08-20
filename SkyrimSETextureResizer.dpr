program SkyrimSETextureResizer;

{$APPTYPE CONSOLE}

{$R *.res}

uses
	System.SysUtils,
	System.IOUtils,
	System.Classes,
	System.Types,
	System.Generics.Collections,
    System.StrUtils,
    System.Threading,
    Windows,
    DosCommand;

function GetDDSResolution(strDDSPath: string): TArray<string>;
var
	filestreamDDS: TFileStream;
    iHeight, iWidth: integer;
    tarrayResolution: TArray<string>;
begin

    filestreamDDS := TFileStream.Create(strDDSPath, fmOpenRead or fmShareDenyWrite);

    filestreamDDS.Seek($0C, soFromBeginning);
    filestreamDDS.ReadBuffer(iHeight, 4);

    filestreamDDS.Seek($10, soFromBeginning);
    filestreamDDS.ReadBuffer(iWidth, 4);

    filestreamDDS.Free;

    tarrayResolution := TArray<string>.Create();
	SetLength(tarrayResolution, 2);

    tarrayResolution[0] := IntToStr(iWidth);
    tarrayResolution[1] := IntToStr(iHeight);

    Result := tarrayResolution;

end;

var
	tstrlistDDSFiles, tstrlistDDSResolution, tstrlistResForMipmapLevel, tstrlistMipmapLevel,
    tstrlistArchiveName, tstrlistArchivePath, tstrlistBSAArchiveNames: TStringList;
	strAppDir, strBSAPath, strBSAName, strDOSCommand,
    strToCheck, strTexture, strOriginalTexture, strNewPath: string;
    strarrayBSAFiles, strarrayDDSFiles, strarrayResolution, strarrayResolutionFromList: TArray<string>;
    tarrayDDSResolution: TArray<integer>;
    tstrarrayResolution: TStringDynArray;
    dosToRun: TDosCommand;
    phandleDOS: THandle;
    iCounter, iArchiveNameCounter, iDDSIndex, iSmallestRes, iMipmapIndex, iNumArchiveNames,
    iTextureIndex: integer;
    cExitCode: Cardinal;
begin

    //Fill key:value array with resolution:mipmap

	tstrlistResForMipmapLevel := TStringList.Create;
    tstrlistMipmapLevel := TStringList.Create;
    tstrlistArchiveName := TStringList.Create;
    tstrlistArchivePath := TStringList.Create;
    tstrlistBSAArchiveNames := TStringList.Create;

    tstrlistResForMipmapLevel.Add('1');
    tstrlistMipmapLevel.Add('0');
    tstrlistResForMipmapLevel.Add('2');
    tstrlistMipmapLevel.Add('0');
    tstrlistResForMipmapLevel.Add('4');
    tstrlistMipmapLevel.Add('0');
    tstrlistResForMipmapLevel.Add('8');
    tstrlistMipmapLevel.Add('1');
    tstrlistResForMipmapLevel.Add('16');
    tstrlistMipmapLevel.Add('2');
    tstrlistResForMipmapLevel.Add('32');
    tstrlistMipmapLevel.Add('3');
    tstrlistResForMipmapLevel.Add('64');
    tstrlistMipmapLevel.Add('4');
    tstrlistResForMipmapLevel.Add('128');
    tstrlistMipmapLevel.Add('5');
    tstrlistResForMipmapLevel.Add('256');
    tstrlistMipmapLevel.Add('6');
    tstrlistResForMipmapLevel.Add('512');
    tstrlistMipmapLevel.Add('7');
    tstrlistResForMipmapLevel.Add('1024');
    tstrlistMipmapLevel.Add('8');
    tstrlistResForMipmapLevel.Add('2048');
    tstrlistMipmapLevel.Add('9');
    tstrlistResForMipmapLevel.Add('4096');
    tstrlistMipmapLevel.Add('10');
    tstrlistResForMipmapLevel.Add('8192');
    tstrlistMipmapLevel.Add('11');
    tstrlistResForMipmapLevel.Add('16384');
    tstrlistMipmapLevel.Add('12');

    //End filling key:value array

	strAppDir := GetCurrentDir + '\';

    tstrlistBSAArchiveNames.LoadFromFile(strAppDir + 'TextureArchiveNames.txt');
    iNumArchiveNames := tstrlistBSAArchiveNames.Count - 1;

    tstrlistDDSFiles := TStringList.Create;
    tstrlistDDSFiles.LoadFromFile(strAppDir + 'DDSFiles.txt');

    tstrlistDDSResolution := TStringList.Create;
    tstrlistDDSResolution.LoadFromFile(strAppDir + 'DDSFilesResolutions.txt');

    strarrayBSAFiles := TDirectory.GetFiles(strAppDir, '*.bsa', TSearchOption.soTopDirectoryOnly);

	try

    	if Length(strarrayBSAFiles) > 0 then
            for iCounter := 0 to Length(strarrayBSAFiles) - 1 do begin

                WriteLn('Printing BSA File!');
                strBSAPath := strArrayBSAFiles[iCounter];
                WriteLn(strBSAPath);

                strBSAName := ChangeFileExt(ExtractFileName(strBSAPath), '');
                WriteLn(strBSAName);

                CreateDir(strAppDir + strBSAName);

                //Got to create our command line argument. We'll do it in stages, so it is easier to read
                strDOSCommand := '"' + strAppDir + 'bsarch.exe' + '" unpack '
                                + '"' + strBSAPath + '" '
                                + '"' + strAppDir + strBSAName + '"';
                WriteLn('Got our DOS Command! It is: ');
                WriteLn(strDOSCommand);
                //ReadLn;

                dosToRun := TDosCommand.Create(nil);
                dosToRun.CommandLine := strDOSCommand;
                WriteLn('Extracting archive ' + strBSAName +', please wait...');
                dosToRun.Execute;

                while dosToRun.EndStatus = TEndStatus.esStill_Active do
                    Sleep(1000);

                dosToRun.Free;

                tstrlistArchiveName.Add(strBSAName);
                tstrlistArchivePath.Add(ExtractFilePath(strBSAPath) + strBSAName);

                strDOSCommand := '';

            end;

        WriteLn('Finished archives!');

    	strarrayDDSFiles := TDirectory.GetFiles(strAppDir, '*.dds', TSearchOption.soAllDirectories);

        //WriteLn('Got DDS Files! ' + IntToStr(Length(strarrayDDSFiles)));

        for iCounter := 0 to Length(strarrayDDSFiles) - 1 do begin

            strTexture := strarrayDDSFiles[iCounter];
            strOriginalTexture := strTexture;

            for iArchiveNameCounter := 0 to iNumArchiveNames do begin

            	//WriteLn('Iterating through archive names! - Current is: ' + tstrlistBSAArchiveNames[iArchiveNameCounter]);

                if pos(tstrlistBSAArchiveNames[iArchiveNameCounter], strTexture) > 0 then begin

                	//WriteLn('BSA name is in texture path!');
                	//Everything is good. Got the correct archive's files.
                    //Now we check strTexture against the lists of dds files to resize

                	//WriteLn(strTexture);

                    //Remove working directory path from texture path

                    strBSAName := tstrlistBSAArchiveNames[iArchiveNameCounter];

                    strTexture := StringReplace(
                    							strTexture,
                                                strAppDir,
                                                '',
                                                [rfReplaceAll]
                                                );
					//Remove BSA folder from texture path
                	strTexture := StringReplace(
                    							strTexture,
                                                strBSAName + '\',
                                                '',
                                                [rfReplaceAll]
                                                );

                    //WriteLn(' ');

                	//WriteLn(strTexture);

					iTextureIndex := tstrlistDDSFiles.IndexOf(strTexture);

                    dosToRun := TDosCommand.Create(nil);

                    try

                      if iTextureindex > -1 then begin

                          WriteLn('Processing texture!');

                          strArrayResolution := TArray<string>.Create();

                          strArrayResolution := SplitString(tstrlistDDSResolution[iTextureIndex], '_');

                          iSmallestRes := StrToint(strArrayResolution[0]);

                          strarrayResolutionFromList := GetDDSResolution(strOriginalTexture);
                          WriteLn(strarrayResolution[0] + ' vs ' + strarrayResolutionFromList[0]);
                          WriteLn(strarrayResolution[1] + ' vs ' + strarrayResolutionFromList[1]);


                          if iSmallestRes > StrToInt(strArrayResolution[1]) then
                              iSmallestRes := StrToInt(strArrayResolution[1]);

                          WriteLn('iSmallestRes set! - ' + IntToStr(iSmallestRes));

                          if (iSmallestRes < StrToInt(strarrayResolutionFromList[0])) and (iSmallestRes < StrToInt(strarrayResolutionFromList[1])) then begin

                              WriteLn('Starting!');

                              iMipMapIndex := tstrlistResForMipmapLevel.IndexOf(IntToStr(iSmallestRes));

                              WriteLn('Got iMipMapIndex!');

                              strNewPath := StringReplace(
                                                          ExtractFileDir(strOriginalTexture),
                                                          strBSAName,
                                                          '_out\' + strBSAName,
                                                          [rfReplaceAll]);

                              WriteLn('Got path for output! - ' +strNewPath);

                              if DirectoryExists(strNewPath) = false then
                                  ForceDirectories(strNewPath);

                              WriteLn('Made directory!');

                              strDOSCommand := '"' + strAppDir + 'texconv.exe' + '" -y -w '
                                      + strArrayResolution[0] + ' -h ' + strarrayResolution[1]
                                      + ' -m ' + tstrlistMipmapLevel[iMipMapIndex] + ' '
                                      + '-o "' + strNewPath + '" '
                                      + '"' + strOriginalTexture + '"';

                              WriteLn(strDOSCommand);
                              //WriteLn('');

                              dosToRun.CommandLine := strDOSCommand;
                              dosToRun.Execute;

                              while dosToRun.EndStatus = TEndStatus.esStill_Active do
			                    Sleep(1);

                              WriteLn('TERMINATING THREAD');
                              GetExitCodeThread(dosToRun.ProcessInformation.hThread, cExitCode);
                              WriteLn(BoolToStr(TerminateThread(dosToRun.ProcessInformation.hThread, cExitCode)));

                              //ReadLn;
                          end
                          else begin
                      		  //

                              strNewPath := StringReplace(
                                                          ExtractFileDir(strOriginalTexture),
                                                          strBSAName,
                                                          '_out\' + strBSAName,
                                                          [rfReplaceAll]);

                              if DirectoryExists(strNewPath) = false then
                                  ForceDirectories(strNewPath);

                              CopyFile(PChar(strOriginalTexture), PChar(strNewPath + ExtractFileName(strOriginalTexture)), True);

                          end;

                      end;

                    finally

                    	dosToRun.Free;

                    end;

                    //ReadLn;

                end;

            end;

        end;

        

	except

    	on E: Exception do begin

          Writeln(E.ClassName, ': ', E.Message);
          ReadLn;

        end;

	end;

    tstrlistDDSFiles.Free;
    tstrlistDDSResolution.Free;

    tstrlistResForMipmapLevel.Free;
    tstrlistMipmapLevel.Free;

    tstrlistArchiveName.Free;
    tstrlistArchivePath.Free;
    tstrlistBSAArchiveNames.Free;

end.
