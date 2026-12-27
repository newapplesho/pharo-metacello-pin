"
I find, read and write the `metacello.lock` of an `MPinDirectoryProject`.

`file` is the nearest one between the directory of the project and the root of its git
repository, or the one set with `file:`. A new one goes into the root of the repository, or
into the directory if there is no repository. Locking starts from it and keeps its commits
(`MPinLocker>>previous:`). It names the directory, so that two projects in one repository
cannot overwrite each other's lock. `stored` is my file, read once.
"
Class {
	#name : #MPinProjectLock,
	#superclass : #Object,
	#instVars : [
		'project',
		'file',
		'stored'
	],
	#category : #'MetacelloPin-Lock'
}

{ #category : #'instance creation' }
MPinProjectLock class >> on: aDirectoryProject [

	^ self new
		  setProject: aDirectoryProject;
		  yourself
]

{ #category : #private }
MPinProjectLock >> baselines [

	| baselines |
	baselines := project baselinesToLock.
	baselines ifEmpty: [
		^ MPinError signal: 'no BaselineOf* in ' , project directory fullName ].
	^ baselines
]

{ #category : #checking }
MPinProjectLock >> checkUpToDateFor: aBaselineName [
	"Signal MPinError if my file cannot be used as it is to load the baseline aBaselineName,
	or all of them if it is nil. This does not use the network."

	| lockfile missing |
	lockfile := self lockfile ifNil: [
		            ^ MPinError signal: 'no ' , self file fullName , '; run metacello-pin lock' ].
	(lockfile hasBaselines: self baselines) ifFalse: [
		^ MPinError signal: self file fullName , ' is out of date; run metacello-pin lock' ].
	missing := aBaselineName
		           ifNil: [ lockfile missing ]
		           ifNotNil: [ (lockfile planFor: aBaselineName) missing ].
	missing ifNotEmpty: [
			MPinError signal: self file fullName , ' has no commit for '
				, (', ' join: (missing asArray collect: [ :each | each printString ]) sorted)
				, '; run metacello-pin lock on this Pharo version' ]
]

{ #category : #accessing }
MPinProjectLock >> directoryName [
	"Answer the directory of the project relative to my file, or '.' if they are the same."

	| path |
	path := (self projectDirectory relativeTo: self file parent) pathString.
	^ path ifEmpty: [ '.' ] ifNotEmpty: [ path ]
]

{ #category : #accessing }
MPinProjectLock >> file [
	"Answer the file reference of metacello.lock, which may not exist yet."

	^ file ifNil: [ file := self nearestFile ]
]

{ #category : #accessing }
MPinProjectLock >> file: aFileReference [

	file := aFileReference asAbsolute canonicalize.
	stored := nil
]

{ #category : #private }
MPinProjectLock >> folders [
	"Answer the directory of the project and its parents up to the root of the git repository,
	or only the directory if it is not in one."

	| folders |
	folders := OrderedCollection with: self projectDirectory.
	[ (folders last / '.git') exists ] whileFalse: [
			folders last isRoot ifTrue: [ ^ { folders first } ].
			folders add: folders last parent ].
	^ folders
]

{ #category : #testing }
MPinProjectLock >> isForProject [
	"Answer whether my file exists and is for this project. Another project in the repository
	may have one that is not."

	^ self storedLockfile
		  ifNil: [ false ]
		  ifNotNil: [ :lockfile | lockfile directory = self directoryName ]
]

{ #category : #testing }
MPinProjectLock >> isForMovedProject [
	"Answer whether my file names another directory that does not exist any more. The project
	was probably moved then, and the file is still its own, not another project's."

	| lockfile |
	lockfile := self storedLockfile ifNil: [ ^ false ].
	^ lockfile directory ~= self directoryName and: [
		  (self file parent resolveString: lockfile directory) isDirectory not ]
]

{ #category : #locking }
MPinProjectLock >> lockerWith: aResolver [

	^ (MPinLocker resolver: aResolver)
		  previous: self lockfile;
		  yourself
]

{ #category : #accessing }
MPinProjectLock >> lockfile [
	"Answer the MPinLockfile in my file, or nil if there is none."

	| lockfile |
	lockfile := self storedLockfile ifNil: [ ^ nil ].
	lockfile directory = self directoryName ifFalse: [
			MPinError signal: self file fullName , ' is for the directory ' , lockfile directory
				, ', not ' , self directoryName
				, '. Use --lockfile to give this directory its own file, or if you moved it, change #directory' ].
	^ lockfile
]

{ #category : #locking }
MPinProjectLock >> lockUsing: aLocker [

	^ (aLocker lockBaselines: self baselines)
		  directory: self directoryName;
		  yourself
]

{ #category : #locking }
MPinProjectLock >> lockWith: aResolver [

	^ self lockUsing: (self lockerWith: aResolver)
]

{ #category : #private }
MPinProjectLock >> nearestFile [

	| folders |
	folders := self folders.
	^ (folders detect: [ :each | (each / MPinLockfile fileName) exists ] ifNone: [ folders last ])
	  / MPinLockfile fileName
]

{ #category : #private }
MPinProjectLock >> projectDirectory [
	"Answer the directory without .. in its path, so that parent leads to the root."

	^ project directory asAbsolute canonicalize
]

{ #category : #initialization }
MPinProjectLock >> setProject: aDirectoryProject [

	project := aDirectoryProject
]

{ #category : #private }
MPinProjectLock >> storedLockfile [
	"Answer the MPinLockfile in my file, whatever directory it names, or nil if there is none."

	self file exists ifFalse: [ ^ nil ].
	^ stored ifNil: [ stored := MPinLockfile fromString: self file contents ]
]

{ #category : #writing }
MPinProjectLock >> write: aLockfile [

	aLockfile writeStonTo: self file.
	stored := nil
]
