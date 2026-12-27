Extension { #name : #MPinDirectoryProject }

{ #category : #'*MetacelloPin-Lock' }
MPinDirectoryProject >> lockWith: aResolver [
	"Start from my metacello.lock, if there is one. This does not write it."

	^ (MPinProjectLock on: self) lockWith: aResolver
]
