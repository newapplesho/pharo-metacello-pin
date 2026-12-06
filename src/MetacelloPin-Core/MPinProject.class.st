"
I am the abstract source of baseline code to check, pin, lock and update.
`MPinDirectoryProject` reads baselines from Tonel or FileTree files on disk for the CLI;
`MPinImageProject` reads classes loaded in the image for the GUI. `pinWith:` and
`updateWith:` both go through `rewriteWith:`, passing an `MPinPinner` or an `MPinUpdater`.

For a Playground, `check`, `pinAll`, `outdated`, `update`, `updatePackage:`,
`updatePackage:to:` and `lock` do the same as the CLI commands. They ask GitHub unless
`resolver:` gave another resolver, and answer an `MPinReport` (an `MPinLockfile` for
`lock`) that prints like the CLI.
"
Class {
	#name : #MPinProject,
	#superclass : #Object,
	#instVars : [
		'resolver'
	],
	#category : #'MetacelloPin-Core'
}

{ #category : #shortcuts }
MPinProject >> check [
	"Answer my references, without asking GitHub."

	^ MPinReport on: self occurrences
]

{ #category : #shortcuts }
MPinProject >> lock [
	"Answer the lockfile of my dependency tree. It prints as the lock script."

	^ self lockWith: self resolver
]

{ #category : #shortcuts }
MPinProject >> outdated [
	"Answer my references with the newer versions of each pinned one."

	^ MPinReport on: (self outdatedWith: self resolver)
]

{ #category : #shortcuts }
MPinProject >> pinAll [
	"Pin every unpinned reference, like the pin command. (Object>>pin is something else:
	it pins an object in memory.)"

	^ MPinReport on: (self pinWith: self resolver)
]

{ #category : #accessing }
MPinProject >> resolver [
	"Answer the resolver the shortcuts use. Without resolver:, each call gets a new
	MPinGitHubResolver, so it sees the tags GitHub has now."

	^ resolver ifNil: [ MPinGitHubResolver new ]
]

{ #category : #accessing }
MPinProject >> resolver: aResolver [

	resolver := aResolver
]

{ #category : #shortcuts }
MPinProject >> update [
	"Move every pinned reference to its newest version and answer the ones that moved or
	failed."

	^ self updateReportWith: self updater
]

{ #category : #shortcuts }
MPinProject >> updatePackage: aName [
	"Move only the baseline aName to its newest version, like update --package aName.
	(update: is taken by Object, for change notifications.)"

	^ self updateReportWith: (self updater
			   projectName: aName;
			   yourself)
]

{ #category : #shortcuts }
MPinProject >> updatePackage: aName to: aRef [
	"Move the baseline aName to the tag, branch or SHA aRef, like update --package
	aName@aRef."

	^ self updateReportWith: (self updater
			   projectName: aName;
			   ref: aRef;
			   yourself)
]

{ #category : #private }
MPinProject >> updateReportWith: anUpdater [

	^ MPinReport on: ((self updateWith: anUpdater) select: [ :each |
			   each appliedUpdate notNil or: [ each errorMessage notNil ] ])
]

{ #category : #private }
MPinProject >> updater [

	^ MPinUpdater resolver: self resolver
]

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
