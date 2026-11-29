"
I am the abstract source of baseline code to check, pin, lock and update.
`MPinDirectoryProject` reads baselines from Tonel or FileTree files on disk for the CLI;
`MPinImageProject` reads classes loaded in the image for the GUI. `pinWith:` and
`updateWith:` both go through `rewriteWith:`, passing an `MPinPinner` or an `MPinUpdater`.
"
Class {
	#name : #MPinProject,
	#superclass : #Object,
	#category : #'MetacelloPin-Core'
}

{ #category : #locking }
MPinProject >> lockWith: aResolver [

	^ (MPinLocker resolver: aResolver) lock: self occurrences
]

{ #category : #accessing }
MPinProject >> occurrences [

	self subclassResponsibility
]

{ #category : #updating }
MPinProject >> outdatedWith: aResolver [
	"Answer my occurrences, each pinned GitHub baseline annotated with the versions it can
	move to or the error from the check."

	| finder occurrences |
	finder := MPinUpdateFinder resolver: aResolver.
	occurrences := self occurrences.
	occurrences do: [ :each | finder check: each ].
	^ occurrences
]

{ #category : #pinning }
MPinProject >> pinWith: aResolver [
	"Pin my unpinned references and answer all my occurrences, the newly pinned ones with
	their SHA or error."

	^ self rewriteWith: (MPinPinner resolver: aResolver)
]

{ #category : #private }
MPinProject >> rewriteWith: aRewriter [
	"Rewrite my baselines with aRewriter (an MPinPinner or an MPinUpdater) and answer all
	my occurrences, with what aRewriter recorded on them."

	self subclassResponsibility
]

{ #category : #updating }
MPinProject >> updateWith: anUpdater [
	"Move my pinned references to the versions anUpdater (an MPinUpdater) chooses and
	answer all my occurrences, the moved ones with their update or error."

	^ self rewriteWith: anUpdater
]

{ #category : #accessing }
MPinProject >> scanner [

	^ MPinScanner new
]
