#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '6.0.0'; MaximumVersion = '6.*'; GUID = 'a699dea5-2c73-4616-a270-1f7abb777e71' }

[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSReviewUnusedParameter', '',
    Justification = 'Required for Pester tests'
)]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSUseDeclaredVarsMoreThanAssignments', '',
    Justification = 'Required for Pester tests'
)]
[CmdletBinding()]
param()

Describe 'Update-ElvUI' {
    It 'Should be available' {
        Get-Command Update-ElvUI -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
    }
    It 'Should have WoWPath parameter' {
        (Get-Command Update-ElvUI).Parameters.ContainsKey('WoWPath') | Should -BeTrue
    }
    It 'Should have Flavor parameter' {
        (Get-Command Update-ElvUI).Parameters.ContainsKey('Flavor') | Should -BeTrue
    }
    It 'Should have Force parameter' {
        (Get-Command Update-ElvUI).Parameters.ContainsKey('Force') | Should -BeTrue
    }
    It 'Should throw when WoW path does not exist' {
        { Update-ElvUI -WoWPath 'TestDrive:\NonExistent' } | Should -Throw
    }
}
