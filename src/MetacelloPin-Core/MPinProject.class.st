"
I am a set of baselines to check, pin, lock and update, each an `MPinBaselineSource`.
`MPinDirectoryProject` finds them in Tonel or FileTree files on disk for the CLI;
`MPinImageProject` is one class loaded in the image, for the GUI.

For a Playground, `check`, `pinAll`, `outdated`, `update`, `updatePackage:`,
`updatePackage:to:` and `lock` do the same as the CLI commands. They ask the host of each
repository, such as GitHub, unless `resolver:` gave another resolver, and answer an
`MPinReport` (an `MPinLockfile` for `lock`) that prints like the CLI. `MetacelloPin-Lock` adds
`lock` and what it needs.
"
Class {
	#name : #MPinProject,
	#superclass : #Object,
	#instVars : [
		'resolver'
	],
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #shortcuts }
MPinProject >> check [
	"Answer my references, without using the network."

	^ MPinReport on: self occurrences
]

{ #category : #accessing }
MPinProject >> occurrences [

	^ self sources flatCollect: [ :each | each occurrences ]
]

{ #category : #accessing }
MPinProject >> occurrencesRead [
	"Answer the occurrences that Metacello reads, with the inherited ones."

	^ self sources flatCollect: [ :each | each occurrencesRead ]
]

{ #category : #shortcuts }
MPinProject >> outdated [
	"Answer my references with the newer versions of each pinned one."

	^ MPinReport on: (self outdatedWith: self resolver)
]

{ #category : #updating }
MPinProject >> outdatedWith: aResolver [
	"Answer my occurrences, each pinned one annotated with the versions it can move to or
	the error from the check."

	| finder occurrences |
	finder := MPinUpdateFinder resolver: aResolver.
	occurrences := self occurrences.
	occurrences do: [ :each | finder check: each ].
	^ occurrences
]

{ #category : #shortcuts }
MPinProject >> pinAll [
	"Pin every unpinned reference, like the pin command. (Object>>pin is something else:
	it pins an object in memory.)"

	^ MPinReport on: (self pinWith: self resolver)
]

{ #category : #pinning }
MPinProject >> pinWith: aResolver [
	"Pin my unpinned references and answer all my occurrences, the newly pinned ones with
	their SHA or error."

	^ self rewriteWith: (MPinPinner resolver: aResolver)
]

{ #category : #accessing }
MPinProject >> resolver [
	"Answer the resolver the shortcuts use. Without resolver:, each call gets a new one, so
	it sees the tags there are now."

	^ resolver ifNil: [ MPinResolver default ]
]

{ #category : #accessing }
MPinProject >> resolver: aResolver [

	resolver := aResolver
]

{ #category : #private }
MPinProject >> rewriteWith: aRewriter [
	"Rewrite my baselines with aRewriter (an MPinRewriter) and answer all my occurrences,
	with what aRewriter recorded on them."

	^ self sources flatCollect: [ :each | each rewriteWith: aRewriter ]
]

{ #category : #accessing }
MPinProject >> sources [
	"Answer the MPinBaselineSource of each of my baselines."

	self subclassResponsibility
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

	^ (MPinReport on: (self updateWith: anUpdater)) changesOnly
]

{ #category : #updating }
MPinProject >> updateWith: anUpdater [
	"Move my pinned references to the versions anUpdater (an MPinUpdater) chooses and
	answer all my occurrences, the moved ones with their update or error."

	^ self rewriteWith: anUpdater
]

{ #category : #private }
MPinProject >> updater [

	^ MPinUpdater resolver: self resolver
]
