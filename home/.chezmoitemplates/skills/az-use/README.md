# az-use skill

Quote parsing/processing is a mess in Windows when wrappers like `az.cmd` are involved.
This skill is for guiding the agent on how to handle multiline text when invoking `az`.

Some existing bug reports / discussions:

- <https://github.com/Azure/azure-cli/issues/32644>
- <https://github.com/Azure/azure-cli/issues/15529>

And good docs about the problem and how to work around it:

- <https://github.com/Azure/azure-cli/blob/dev/doc/quoting-issues-with-powershell.md>
