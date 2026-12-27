"
The host of a repository, such as GitHub, answered that something does not exist, or that it
is not visible without a token. Every `MPinResolver` signals me for that. Any other failure,
such as no connection or a rate limit, is a plain `MPinError`: trying again later may help, so
`lock` stops there, while I am only a warning.
"
Class {
	#name : #MPinNotFoundError,
	#superclass : #MPinError,
	#category : #'MetacelloPin-Core-Errors'
}
