# @immutable
# PowerShell line-comment syntax (`#`) keeps the script valid while locking it.

param(
    [Parameter(Mandatory = $true)][string] $Name
)

"Hello, $Name"
