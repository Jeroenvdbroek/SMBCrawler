# Powershell script to check what files can be read
# Define the path to the CSV file
$folderPath = "C:\Data\SMBCrawler\OutputCSV\"

# Get all CSV files in the folder
$csvFiles = Get-ChildItem -Path $folderPath -Filter *smb*.csv

# Process each CSV file
foreach ($csvFile in $csvFiles) {
    # Read the contents of the CSV file
    $csvData = Get-Content -Path $csvFile.FullName

    # Process each line of the CSV file
    $processedData = foreach ($line in $csvData) {
        # Check if the line contains " \\\ "
        if ($line -match '\\\\') {
            # Remove the part before " \\\ "
            $line = $line -replace '^.*\\\\', ''

            # Ensure there's only one backslash before the share name
            $line = $line -replace '\\{3,}', '\\'

            # Add "\\"
            $line = "\\$line"

            # Remove any trailing quote
            $line -replace '"$', ''
        } else {
            # Output the original line if it doesn't contain " \\\ "
            $line
        }
    }

    # Overwrite the original CSV file with the processed data
    $processedData | Set-Content -Path $csvFile.FullName
}



# Function to crawl through folders and list their contents
function Crawl-Folder ($folderPath) {
    $results = @()
    Write-Host "Checking folder: $folderPath"
    try {
        $files = Get-ChildItem -Path $folderPath
        if ($files) {
            Write-Host ("Accessible files in " + $folderPath + ":")
            $files | ForEach-Object {
                $fileInfo = New-Object PSObject -Property @{
                    "Folder" = $folderPath
                    "FileName" = $_.Name
                }
                $results += $fileInfo
                Write-Host ("  " + $_.Name)
            }
        } else {
            Write-Host "No accessible files in $folderPath"
        }
        $subFolders = Get-ChildItem -Path $folderPath -Directory
        if ($subFolders) {
            $subFolders | ForEach-Object {
                $results += Crawl-Folder $_.FullName
            }
        }
    } catch {
        Write-Host "Error accessing folder: $folderPath"
    }
    return $results
}

# Define the path to the directory containing CSV files
$directoryPath = "C:\Data\SMBCrawler\OutputCSV"

# Get all CSV files in the directory
$csvFiles = Get-ChildItem -Path $directoryPath -Filter *smb*.csv

# Loop through each CSV file and process its contents
foreach ($csvFile in $csvFiles) {
    # Read the contents of the CSV file
    $folders = Import-Csv -Path $csvFile.FullName

    # Initialize an array to store results for this CSV file
    $csvResults = @()

    # Start crawling from the root folder
    foreach ($folder in $folders) {
        $smbPath = $folder.SMBShare
        $folderResults = Crawl-Folder $smbPath
        $csvResults += $folderResults
    }

    # Date
    $currentDate = Get-Date -Format "yyyyMMdd"
    $csvFileName = [System.IO.Path]::GetFileNameWithoutExtension($csvFile.Name)
    $csvExportFile = Join-Path -Path C:\data\SMBCrawler\Results -ChildPath "Results_$csvFileName.csv"

    # Export the results to a CSV file for this input CSV file
    $csvResults | Export-Csv -Path $csvExportFile -NoTypeInformation

    Write-Host "Results for $($csvFile.Name) have been saved to $csvExportFile"
}
