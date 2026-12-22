"
I am a Spec2 window for pinning the baselines loaded in the image. Open me from the World
menu (Library > Metacello Pin) or with `MPinPresenter new open`.

Pick a baseline on the left to list its repository references; the line under the table
counts them by status and suggests the next step. `Pin` rewrites the baseline in the image,
ready to commit with Iceberg. `Lock` resolves the whole dependency tree to commit SHAs and
shows the lock script below without saving it. The lock script is Smalltalk code that
makes Metacello load every dependency at those SHAs. `Save...` writes it to a file you
choose, and the label above the script says whether it is saved. `Pin`, `Lock` and
`Outdated` stay disabled until there is work for them.

`Outdated` looks for newer versions of the pinned references. Select an outdated row,
pick a version under the table and press `Update` to move the pin in the image.
"
Class {
	#name : #MPinPresenter,
	#superclass : #SpPresenter,
	#instVars : [
		'baselineList',
		'occurrenceTable',
		'lockText',
		'refreshButton',
		'pinButton',
		'lockButton',
		'lockLabel',
		'saveButton',
		'lockfile',
		'guideLabel',
		'statusLabel',
		'outdatedButton',
		'versionList',
		'updateButton',
		'checkResolver',
		'resolver'
	],
	#category : #'MetacelloPin-GUI'
}

{ #category : #'world menu' }
MPinPresenter class >> menuCommandOn: aBuilder [
	"Pharo shows the menu named #Tools as Library."

	<worldMenu>
	(aBuilder item: 'Metacello Pin')
		parent: #Tools;
		help: 'Pin Metacello baseline dependencies to commit SHAs';
		action: [ self new open ]
]

{ #category : #accessing }
MPinPresenter >> baselineClasses [

	^ BaselineOf allSubclasses sorted: [ :a :b | a name < b name ]
]

{ #category : #initialization }
MPinPresenter >> connectPresenters [

	baselineList whenSelectionChangedDo: [ :selection |
			self refresh.
			self resetLockPane ].
	occurrenceTable whenSelectionChangedDo: [ :selection |
		self showVersionsOf: selection selectedItem ].
	refreshButton action: [ self refresh ].
	pinButton action: [ self pin ].
	lockButton action: [ self lock ].
	outdatedButton action: [ self outdated ].
	updateButton action: [ self update ].
	saveButton action: [ self save ]
]

{ #category : #layout }
MPinPresenter >> buttonsLayout [

	^ SpBoxLayout newLeftToRight
		  add: refreshButton expand: false;
		  add: pinButton expand: false;
		  add: lockButton expand: false;
		  add: outdatedButton expand: false;
		  add: guideLabel;
		  yourself
]

{ #category : #layout }
MPinPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: self buttonsLayout expand: false;
		  add: (SpPanedLayout newTopToBottom
				   add: (SpPanedLayout newLeftToRight
						    positionOfSlider: 30 percent;
						    add: baselineList;
						    add: (SpBoxLayout newTopToBottom
								     add: occurrenceTable;
								     add: statusLabel expand: false;
								     add: self updateLayout expand: false;
								     yourself);
						    yourself);
				   add: self lockLayout;
				   yourself);
		  yourself
]

{ #category : #testing }
MPinPresenter >> hasReferencesToLock [
	"Inherited references count too: the table does not show them, but Lock follows them."

	^ self selectedProject
		  ifNil: [ false ]
		  ifNotNil: [ :project | project occurrencesRead notEmpty ]
]

{ #category : #initialization }
MPinPresenter >> initializeOccurrenceTable [

	"The Note column shows the versions that Outdated finds. It comes before the long
	Repository column so that it stays visible."

	occurrenceTable := self newTable.
	{
		{ 'Status'. [ :each | each statusString ]. 80 }.
		{ 'Project'. [ :each | each projectName ifNil: [ '-' ] ]. 110 }.
		{ 'Note'. [ :each | each note ]. nil }.
		{ 'Repository'. [ :each | self repositoryLabelOf: each ]. nil } } do: [ :column |
			| tableColumn |
			tableColumn := SpStringTableColumn title: column first evaluated: column second.
			column third ifNotNil: [ :width | tableColumn width: width ].
			occurrenceTable addColumn: tableColumn ]
]

{ #category : #initialization }
MPinPresenter >> initializePresenters [

	baselineList := self newFilteringList
		                items: self baselineClasses;
		                display: [ :each | each name ];
		                yourself.
	self initializeOccurrenceTable.
	self initializeLockPane.
	self initializeButtons.
	guideLabel := self newLabel
		              label:
			              'Select a baseline, then Pin it (in this image), Lock it, or look for newer versions.';
		              yourself.
	statusLabel := self newLabel
		               label: 'Select a baseline on the left.';
		               yourself
]

{ #category : #initialization }
MPinPresenter >> initializeButtons [

	refreshButton := self newButton
		                 label: 'Refresh';
		                 help: 'Scan the selected baseline again';
		                 yourself.
	pinButton := self newButton
		             label: 'Pin';
		             help: 'Replace unpinned refs with commit SHAs in this image';
		             enabled: false;
		             yourself.
	lockButton := self newButton
		              label: 'Lock';
		              help: 'Show the lock script below. It is not saved to a file.';
		              enabled: false;
		              yourself.
	outdatedButton := self newButton
		                  label: 'Outdated';
		                  help: 'Look for newer versions of the pinned references';
		                  enabled: false;
		                  yourself.
	versionList := self newDropList
		               display: [ :each | each description ];
		               enabled: false;
		               yourself.
	updateButton := self newButton
		                label: 'Update';
		                help: 'Move the selected reference to the chosen version in this image';
		                enabled: false;
		                yourself
]

{ #category : #initialization }
MPinPresenter >> initializeLockPane [

	lockText := self newText.
	lockLabel := self newLabel.
	saveButton := self newButton
		              label: 'Save...';
		              help: 'Write the lock script to a file';
		              yourself.
	self resetLockPane
]

{ #category : #initialization }
MPinPresenter >> initializeWindow: aWindowPresenter [

	aWindowPresenter
		title: 'Metacello Pin';
		initialExtent: 1000 @ 650
]

{ #category : #actions }
MPinPresenter >> lock [

	self selectedProject ifNil: [ ^ self ].
	lockfile := [ self selectedProject lockWith: self resolver ]
		            on: MPinError
		            do: [ :error |
				            self resetLockPane.
				            lockLabel label: 'Could not lock: ' , error messageText.
				            ^ self ].
	lockText text: lockfile script.
	lockLabel label:
		'Lock script for ' , baselineList selectedItem name , ': not saved to a file yet.'.
	saveButton enabled: true
]

{ #category : #actions }
MPinPresenter >> outdated [

	self selectedProject ifNil: [ ^ self ].
	checkResolver := self resolver.
	self showChecked: (self selectedProject outdatedWith: checkResolver)
]

{ #category : #layout }
MPinPresenter >> lockLayout [

	^ SpBoxLayout newTopToBottom
		  add: (SpBoxLayout newLeftToRight
				   add: lockLabel;
				   add: saveButton expand: false;
				   yourself)
		  expand: false;
		  add: lockText;
		  yourself
]

{ #category : #actions }
MPinPresenter >> pin [

	| occurrences |
	self selectedProject ifNil: [ ^ self ].
	occurrences := self selectedProject pinWith: self resolver.
	self show: occurrences.
	(occurrences anySatisfy: [ :each | each wasChanged ]) ifTrue: [
			statusLabel label:
				statusLabel label , ' Changed in this image only: commit it with Iceberg.' ]
]

{ #category : #actions }
MPinPresenter >> refresh [

	self show:
		(self selectedProject ifNil: [ #(  ) ] ifNotNil: [ :project | project occurrences ])
]

{ #category : #private }
MPinPresenter >> resetLockPane [

	lockfile := nil.
	lockText text: ''.
	lockLabel label: 'Lock script: press Lock to create it. It is not saved to a file.'.
	saveButton enabled: false
]

{ #category : #private }
MPinPresenter >> show: aCollectionOfOccurrences [
	"Fill the table and the status line, and enable the buttons that have work to do."

	occurrenceTable items: aCollectionOfOccurrences.
	self showVersionsOf: nil.
	statusLabel label: (self summaryOf: aCollectionOfOccurrences).
	lockButton enabled: self hasReferencesToLock.
	outdatedButton enabled:
		(aCollectionOfOccurrences anySatisfy: [ :each | each canBeUpdated ]).
	pinButton enabled:
		(aCollectionOfOccurrences anySatisfy: [ :each | self waitsForPin: each ])
]

{ #category : #private }
MPinPresenter >> showChecked: aCollectionOfOccurrences [
	"Show the result of outdated and select the first outdated row."

	self show: aCollectionOfOccurrences.
	aCollectionOfOccurrences
		detect: [ :each | each isOutdated ]
		ifFound: [ :each | occurrenceTable selectItem: each ]
]

{ #category : #private }
MPinPresenter >> showVersionsOf: anOccurrence [
	"List the versions anOccurrence can move to, newest first."

	| versions |
	versions := (anOccurrence notNil and: [ anOccurrence isOutdated ])
		            ifTrue: [ anOccurrence updates ]
		            ifFalse: [ #(  ) ].
	versionList items: versions.
	versions ifNotEmpty: [ versionList selectIndex: 1 ].
	versionList enabled: versions notEmpty.
	updateButton enabled: versions notEmpty
]

{ #category : #actions }
MPinPresenter >> update [
	"Move the selected reference to the chosen version, then check again so the table shows
	what is still outdated."

	| occurrence choice occurrences |
	occurrence := occurrenceTable selectedItem ifNil: [ ^ self ].
	choice := versionList selectedItem ifNil: [ ^ self ].
	occurrences := self selectedProject updateWith: ((MPinUpdater resolver: checkResolver)
			                update: choice of: occurrence;
			                yourself).
	self showChecked: (self selectedProject outdatedWith: checkResolver).
	statusLabel label: ((occurrences anySatisfy: [ :each | each wasChanged ])
			 ifTrue: [
					 'Updated ' , occurrence projectName , ' to ' , choice label
					 , ' in this image only: commit it with Iceberg, then Lock again.' ]
			 ifFalse: [ 'Nothing updated: the baseline has changed since Outdated ran.' ])
]

{ #category : #layout }
MPinPresenter >> updateLayout [

	^ SpBoxLayout newLeftToRight
		  add: (self newLabel
				   label: 'Move to:';
				   yourself)
		  expand: false;
		  add: versionList;
		  add: updateButton expand: false;
		  yourself
]

{ #category : #private }
MPinPresenter >> waitsForPin: anOccurrence [
	"Answer whether Pin would still change anOccurrence. needsPin alone is not enough: after
	Pin, the occurrence still holds its old reference, so needsPin stays true."

	^ anOccurrence needsPin and: [ anOccurrence wasChanged not ]
]

{ #category : #private }
MPinPresenter >> summaryOf: aCollectionOfOccurrences [
	"Answer the status line: the reference count per status, then the next steps."

	| baseline |
	baseline := baselineList selectedItem ifNil: [ ^ 'Select a baseline on the left.' ].
	aCollectionOfOccurrences ifEmpty: [
			^ baseline name asString , (self hasReferencesToLock
				   ifTrue: [
				   ' has no spec repository: references of its own. Press Lock to lock the inherited ones.' ]
				   ifFalse: [ ' has no spec repository: references, so there is nothing to pin or lock.' ]) ].
	^ baseline name asString , ': ' , (self countsOf: aCollectionOfOccurrences)
	  , (self nextStepsFor: aCollectionOfOccurrences)
]

{ #category : #private }
MPinPresenter >> nextStepsFor: aCollectionOfOccurrences [

	^ String streamContents: [ :stream |
			  (aCollectionOfOccurrences anySatisfy: [ :each | self waitsForPin: each ])
				  ifTrue: [
				  stream nextPutAll: ' Press Pin to replace the unpinned refs with commit SHAs.' ].
			  (aCollectionOfOccurrences anySatisfy: [ :each | each isOutdated ]) ifTrue: [
					  stream nextPutAll:
						  ' Select an outdated row, choose a version and press Update.' ].
			  (aCollectionOfOccurrences anySatisfy: [ :each | self waitsForCheck: each ])
				  ifTrue: [ stream nextPutAll: ' Press Outdated to look for newer versions.' ] ]
]

{ #category : #private }
MPinPresenter >> waitsForCheck: anOccurrence [
	"Answer whether Outdated has yet to look at anOccurrence."

	^ anOccurrence canBeUpdated and: [ anOccurrence outcome isNil ]
]

{ #category : #private }
MPinPresenter >> countsOf: aCollectionOfOccurrences [
	"Answer a string such as '2 unpinned, 1 unsupported.'"

	| counts |
	counts := (aCollectionOfOccurrences collect: [ :each | each statusString ]) asBag.
	^ (', ' join: (counts asSet sorted collect: [ :status |
			    (counts occurrencesOf: status) printString , ' ' , status ])) , '.'
]

{ #category : #private }
MPinPresenter >> repositoryLabelOf: anOccurrence [

	^ anOccurrence reference
		  ifNil: [ anOccurrence literalSource ]
		  ifNotNil: [ :reference | reference url ]
]

{ #category : #accessing }
MPinPresenter >> resolver [
	"Answer a new resolver each time, so that it sees the tags there are now."

	^ resolver ifNil: [ MPinResolver default ]
]

{ #category : #accessing }
MPinPresenter >> resolver: aResolver [

	resolver := aResolver
]

{ #category : #actions }
MPinPresenter >> save [
	"Write the script that Lock created, not the text in the pane, which the user may have
	edited."

	| file |
	lockfile ifNil: [ ^ self ].
	file := UIManager default
		        chooseForSaveFileReference: 'Save lock script'
		        extensions: #( 'st' )
		        path: FileSystem workingDirectory / 'metacello.lock.st'.
	file ifNil: [ ^ self ].
	lockfile writeTo: file.
	lockLabel label: 'Lock script saved to ' , file fullName
]

{ #category : #accessing }
MPinPresenter >> selectedProject [

	^ baselineList selectedItem ifNotNil: [ :class | MPinImageProject on: class ]
]
