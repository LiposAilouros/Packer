Import-Module Appx
Import-Module Dism
$packages = Get-AppxPackage -AllUsers | Where PublisherId -eq 8wekyb3d8bbwe
$user = '*administrateur*'

foreach($package in $packages){
	    if($package.PackageUserInformation.UserSecurityId.Username -like $user){
		            Remove-AppxPackage -Package $package.PackageFullName
			            Remove-AppxProvisionedPackage -Package $package.PackageFullName
				        }
}
